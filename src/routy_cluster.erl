%% routy_cluster.erl — auto-connect med retry + namn-normalisering
-module(routy_cluster).
-export([autoconnect/0]).

autoconnect() ->
  Ns = neighbors(),
  case Ns of
    [] -> ok;
    _  ->
      Reg = env_atom("REG"),
      retry_connect(Reg, Ns, 20, 1000)   % 20 försök, 1s mellan
  end.

%% -------- helpers ----------
neighbors() ->
  case os:getenv("NEIGHBORS") of
    false -> [];
    ""    -> [];
    Str   ->
      [ parse_token(T) || T <- split(Str, $,), T =/= [] ]
  end.

%% "node:reg:logical" -> {RegAtom, LogicalAtom, 'node@node'}
parse_token(Token) ->
  case split(Token, $:) of
    [NodeS, RegS, LogicalS] ->
      NodeLc    = lower(NodeS),
      RegAtom   = list_to_atom(lower(RegS)),
      Logical   = list_to_atom(lower(LogicalS)),
      Long      = list_to_atom(NodeLc ++ "@" ++ NodeLc),
      {RegAtom, Logical, Long};
    _ ->
      io:format("routy_cluster: bad NEIGHBORS token: ~p~n", [Token]),
      error
  end.

retry_connect(_Reg, _Ns, 0, _Delay) ->
  ok;
retry_connect(Reg, Ns0, N, Delay) ->
  Ns = [X || X <- Ns0, X =/= error],
  lists:foreach(
    fun({RegN, Logical, Long}) ->
      case net_adm:ping(Long) of
        pong -> Reg ! {add, Logical, {RegN, Long}};
        pang -> ok
      end
    end, Ns),
  safe_send(Reg, broadcast),
  safe_send(Reg, update),
  timer:sleep(Delay),
  retry_connect(Reg, Ns, N-1, Delay).

safe_send(Reg, Msg) ->
  catch Reg ! Msg, ok.

env_atom(Key) ->
  list_to_atom(os:getenv(Key)).

lower(S) ->
  [ if C >= $A, C =< $Z -> C + 32; true -> C end || C <- S ].

%% enkel split
split(Str, Sep) -> split(Str, Sep, [], []).
split([], _Sep, Curr, Acc) ->
  lists:reverse([lists:reverse(Curr)|Acc]);
split([Sep|Rest], Sep, Curr, Acc) ->
  split(Rest, Sep, [], [lists:reverse(Curr)|Acc]);
split([C|Rest], Sep, Curr, Acc) ->
  split(Rest, Sep, [C|Curr], Acc).
