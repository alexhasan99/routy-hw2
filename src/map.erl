%%%-------------------------------------------------------------------
%%% @author Mohamad_H
%%% @copyright (C) 2025, <COMPANY>
%%% @doc
%%%
%%% @end
%%% Created : 11. Sept 2025 14:26
%%%-------------------------------------------------------------------
-module(map).
-author("Mohamad_H").

%% API
-export([new/0, update/3, reachable/2, all_nodes/1]).



new() -> [].


update(Node, Links, Map) ->
  CleanLinks = lists:usort([L || L <- Links, L =/= Node]),
  MapNoOld   = lists:keydelete(Node, 1, Map),
  [{Node, CleanLinks} | MapNoOld].

reachable(Node, Map) ->
  case lists:keyfind(Node, 1, Map) of
    {_, Links} -> Links;
    false -> []
  end.

all_nodes(Map) ->
  Keys  = [N  || {N, _Links} <- Map],
  Dests = [L  || {_N, Links} <- Map, L <- Links],
  lists:usort(Keys ++ Dests).
