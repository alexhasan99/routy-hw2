%% routy.erl — routerprocess
-module(routy).
-export([start/2, stop/1, status/1, add/3, remove/2, broadcast/1, update/1, send/3]).

start(Reg, Name) ->
  register(Reg, spawn(fun() -> init(Name) end)).

stop(Reg) ->
  Reg ! stop, ok.

status(Reg) ->
  Reg ! {status, self()},
  receive {status, S} -> S end.

add(Reg, N, Pid)    -> Reg ! {add, N, Pid}, ok.
remove(Reg, N)      -> Reg ! {remove, N}, ok.
broadcast(Reg)      -> Reg ! broadcast, ok.
update(Reg)         -> Reg ! update, ok.
send(Reg, To, Msg)  -> Reg ! {send, To, Msg}, ok.

%% -------- intern loop --------
init(Name) ->
  Intf  = intf:new(),
  Map   = map:new(),
  Table = dijkstra:table(intf:list(Intf), Map),
  Hist  = hist:new(Name),
  loop(Name, 0, Hist, Intf, Table, Map).

loop(Name, N, Hist, Intf, Table, Map) ->
  receive
  %% — grannhantering —
    {add, Node, Pid} ->
      Ref   = erlang:monitor(process, Pid),
      Intf1 = intf:add(Node, Ref, Pid, Intf),
      %% autosprid + rebuild
      intf:broadcast({links, Name, N, intf:list(Intf1)}, Intf1),
      loop(Name, N+1, Hist, Intf1,
        dijkstra:table(intf:list(Intf1), Map), Map);

    {remove, Node} ->
      Intf1 = case intf:ref(Node, Intf) of
                {ok, Ref} -> erlang:demonitor(Ref), intf:remove(Node, Intf);
                notfound  -> Intf
              end,
      intf:broadcast({links, Name, N, intf:list(Intf1)}, Intf1),
      loop(Name, N+1, Hist, Intf1,
        dijkstra:table(intf:list(Intf1), Map), Map);

    {'DOWN', Ref, process, _Pid, _Reason} ->
      case intf:name(Ref, Intf) of
        {ok, Down} ->
          io:format("~p: exit received from ~p~n", [Name, Down]),
          Intf1 = intf:remove(Down, Intf),
          intf:broadcast({links, Name, N, intf:list(Intf1)}, Intf1),
          loop(Name, N+1, Hist, Intf1,
            dijkstra:table(intf:list(Intf1), Map), Map);
        notfound ->
          loop(Name, N, Hist, Intf, Table, Map)
      end;

  %% — lägesrapport —
    {status, From} ->
      From ! {status, {Name, N, Hist, Intf, Table, Map}},
      loop(Name, N, Hist, Intf, Table, Map);

  %% — link-state —
    {links, Node, R, Links} ->
      case hist:update(Node, R, Hist) of
        {new, Hist1} ->
          intf:broadcast({links, Node, R, Links}, Intf),
          Map1 = map:update(Node, Links, Map),
          loop(Name, N, Hist1, Intf, Table, Map1);
        old ->
          loop(Name, N, Hist, Intf, Table, Map)
      end;

  %% — rebuild explicit —
    update ->
      loop(Name, N, Hist, Intf, dijkstra:table(intf:list(Intf), Map), Map);

  %% — broadcast explicit —
    broadcast ->
      intf:broadcast({links, Name, N, intf:list(Intf)}, Intf),
      loop(Name, N+1, Hist, Intf, Table, Map);

  %% — routing —
    {route, Name, _From, Message} ->
      io:format("~p: received message ~p~n", [Name, Message]),
      loop(Name, N, Hist, Intf, Table, Map);

    {route, To, _From, Message} ->
      case dijkstra:route(To, Table) of
        {ok, Gw} ->
          case intf:lookup(Gw, Intf) of
            {ok, Pid} -> Pid ! {route, To, Name, Message};
            notfound  -> ok
          end;
        notfound -> ok
      end,
      loop(Name, N, Hist, Intf, Table, Map);

  %% — lokalt api —
    {send, To, Message} ->
      self() ! {route, To, Name, Message},
      loop(Name, N, Hist, Intf, Table, Map);

    stop ->
      ok
  end.
