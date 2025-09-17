%% hist.erl — anti-loop (senaste sekvens per nod)
-module(hist).
-export([new/1, update/3]).

new(Self) ->
  [{Self, infinity}].   % egna meddelanden ska aldrig åter-forwardas

%% old | {new, History'}
update(Node, N, History) ->
  case lists:keyfind(Node, 1, History) of
    {_, infinity} -> old;
    {_, Last} when N =< Last -> old;
    {_, _Last} ->
      H1 = lists:keydelete(Node, 1, History),
      {new, [{Node, N} | H1]};
    false ->
      {new, [{Node, N} | History]}
  end.
