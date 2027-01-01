% Run with:  swipl -g run_tests -t halt tests/tests.pl
:- use_module(library(plunit)).
:- use_module(library(lists)).
:- use_module('../src/knowledge_base').
:- use_module('../src/engine').
:- use_module('../src/ui').

:- begin_tests(knowledge_base).

test(ids_are_unique) :-
    findall(Id, game(Id, _, _, _, _, _, _, _, _), Ids),
    sort(Ids, Unique),
    length(Ids, N),
    length(Unique, N).

test(every_game_uses_known_vocabulary) :-
    forall(game(_, Title, Gs, Ps, Ms, Vs, D, B, Age),
           ( string(Title), integer(Age),
             Gs = [_|_], Ps = [_|_], Ms = [_|_], Vs = [_|_],
             forall(member(G, Gs), genre(G)),
             forall(member(P, Ps), platform(P)),
             forall(member(M, Ms), mode(M)),
             forall(member(V, Vs), vibe(V)),
             difficulty(D, _), budget(B, _) )).

:- end_tests(knowledge_base).

:- begin_tests(engine).

test(hard_limits_are_respected) :-
    Profile = [platform(switch), mode(coop), budget(low), age(10), vibe(funny)],
    recommend(Profile, 50, Recs),
    Recs = [_|_],
    forall(member(rec(_, Id, _), Recs),
           ( game(Id, _, _, Ps, Ms, _, _, B, Min),
             memberchk(switch, Ps), memberchk(coop, Ms),
             B \== full, Min =< 10 )).

test(perfect_match_scores_100, Score == 100) :-
    match_score([genre(roguelike), vibe(intense), difficulty(hard)],
                hades, Score, _).

% Stardew Valley relates to strategy through simulation and rpg; one counts.
test(related_genre_earns_partial_credit,
     Score-Reasons == 40-[related_genre(simulation, strategy)]) :-
    match_score([genre(strategy)], stardew_valley, Score, Reasons).

test(best_match_first) :-
    recommend([genre(rpg), vibe(story)], 50, Recs),
    findall(S, member(rec(S, _, _), Recs), Scores),
    sort(0, @>=, Scores, Scores).

test(respects_requested_count) :-
    recommend([genre(action)], 3, Recs),
    length(Recs, 3).

test(liked_games_are_not_recommended_back) :-
    similar_games(hades, 50, Recs),
    Recs = [_|_],
    \+ memberchk(rec(_, hades, _), Recs).

test(similarity_is_symmetric) :-
    similarity(hades, celeste, S),
    similarity(celeste, hades, S).

test(similarity_to_self, S =:= 1) :-
    similarity(portal_2, portal_2, S).

test(no_preferences_gives_no_recommendations, Recs == []) :-
    recommend([], 5, Recs).

test(impossible_limits_give_no_recommendations, Recs == []) :-
    recommend([age(2), genre(horror)], 5, Recs).

:- end_tests(engine).

:- begin_tests(ui).

test(parses_mixed_separators, L == [1, 3, 4]) :- parse_choices("1, 3 4", 5, L).
test(removes_duplicates, L == [2]) :- parse_choices("2,2", 5, L).
test(empty_means_skip, L == []) :- parse_choices("", 5, L).
test(rejects_out_of_range, fail) :- parse_choices("9", 5, _).
test(rejects_text, fail) :- parse_choices("rpg", 5, _).

test(every_reason_has_text) :-
    forall(( game(Id, _, _, _, _, _, _, _, _), genre(G), vibe(V) ),
           ( match_score([genre(G), vibe(V), difficulty(easy), likes(hades)],
                         Id, _, Reasons),
             forall(member(R, Reasons), ( reason_text(R, T), string(T) )) )).

:- end_tests(ui).
