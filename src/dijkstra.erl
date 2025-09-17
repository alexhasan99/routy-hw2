%% dijkstra.erl — enkel och nybörjarvänlig variant
%% Sorted-listan är [{Node, Dist, Gateway}] och hålls sorterad på Dist (minst först).

-module(dijkstra).
-export([entry/2, replace/4, update/4, iterate/3, table/2, route/2]).

%% ------------------------------------------------------------
%% 1) Slå upp nuvarande distansen för en nod i Sorted.
%%    Returnerar Dist (eller 0 om noden saknas).
entry(Node, Sorted) ->
  case lists:keyfind(Node, 1, Sorted) of
    {_, D, _} -> D;
    false     -> 0
  end.

%% ------------------------------------------------------------
%% 2) Ersätt posten för Node med {Node, N, Gateway} och sortera om.
replace(Node, N, Gateway, Sorted) ->
  New = [ case E of
            {Node, _, _} -> {Node, N, Gateway};
            _            -> E
          end
    || E <- Sorted ],
  sort_by_dist(New).

%% ------------------------------------------------------------
%% 3) Förbättra Node om ny distans N är kortare.
%%    Om Node saknas (entry=0) gör vi inget (kravet i labben).
update(Node, N, Gateway, Sorted) ->
  case entry(Node, Sorted) of
    0 -> Sorted;                         % saknas: skapa inte här
    Old when N < Old -> replace(Node, N, Gateway, Sorted);
    _ -> Sorted
  end.

%% ------------------------------------------------------------
%% 4) Iterera igenom Sorted (minsta Dist först),
%%    bygg upp routing-tabellen och uppdatera grannar steg för steg.
iterate([], _Map, Table) ->
  Table;
iterate([{_N, inf, _}|_], _Map, Table) ->
  Table;                                   % resten är onåbara
iterate([{Node, Dist, Gw} | Tail], Map, Table) ->
  Neigh  = map:reachable(Node, Map),
  Tail1  = update_neighbors(Neigh, Dist+1, Gw, Tail),
  iterate(Tail1, Map, [{Node, Gw} | Table]).

%% ------------------------------------------------------------
%% 5) Bygg startlistan och kör iterate.
table(Gateways, Map) ->
  Nodes   = map:all_nodes(Map),
  Sorted0 = init_sorted(Nodes, Gateways),
  iterate(Sorted0, Map, []).

%% ------------------------------------------------------------
%% 6) Slå upp gateway i färdig tabell.
route(Node, Table) ->
  case lists:keyfind(Node, 1, Table) of
    {_, Gw} -> {ok, Gw};
    false   -> notfound
  end.

%% ===================== Interna hjälpare =====================

%% Starta med gateways på distans 0 (gw = sig själv), övriga 'inf', och sortera.
init_sorted(Nodes, Gateways) ->
  Entries = [ case lists:member(N, Gateways) of
                true  -> {N, 0,   N};
                false -> {N, inf, unknown}
              end
    || N <- Nodes ],
  sort_by_dist(Entries).

%% Uppdatera alla grannar i Tail: om (Dist+1) är kortare, förbättra posten.
update_neighbors([], _NewDist, _Gw, Tail) ->
  Tail;
update_neighbors([R | Rs], NewDist, Gw, Tail) ->
  Tail1 = update(R, NewDist, Gw, Tail),
  update_neighbors(Rs, NewDist, Gw, Tail1).

%% Stabil sortering på Dist (minst först).
sort_by_dist(List) ->
  lists:sort(fun({_, D1, _}, {_, D2, _}) -> D1 < D2 end, List).
