% Run with:  swipl -g run_tests -t halt tests/tests.pl
:- use_module(library(plunit)).
:- use_module(library(lists)).
:- use_module('../src/knowledge_base').
:- use_module('../src/engine').
:- use_module('../src/ui').
:- use_module('../src/chat').
:- use_module('../src/server').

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

:- begin_tests(chat).

understands(Text, Prefs) :- understand(Text, prefs(Prefs)).

test(full_sentence, P == [vibe(relaxing), mode(coop), platform(switch), avoid(vibe(scary))]) :-
    understands("A relaxing co-op game for Switch, nothing scary!", P).
test(dont_like, P == [avoid(genre(horror)), genre(rpg)]) :-
    understands("I don't like horror but I love RPGs", P).
test(negated_list, P == [avoid(genre(horror)), avoid(genre(shooter))]) :-
    understands("no horror or shooters", P).
test(negation_ends_with_sentence, P == [avoid(genre(horror)), genre(puzzle)]) :-
    understands("No horror. Puzzle games", P).
test(similar_game, P == [likes(hades)]) :- understands("something like Hades", P).
test(longest_title_wins, P == [likes(mario_kart_8)]) :-
    understands("I love Mario Kart", P).
test(not_too_hard, P == [difficulty(medium)]) :- understands("not too hard", P).
test(ages, [forall(member(T, ["I'm 12", "i am 12", "12", "for a 12 year old", "Age 12"])),
            P == [age(12)]]) :-
    understands(T, P).
test(intents, [forall(member(T-M, ["hello"-greeting, "Show more"-more, "Start over"-reset,
                                   "Doesn't matter"-skip, "qwerty"-unknown, ""-refresh])),
               X == M]) :-
    understand(T, X).

test(every_title_is_understood) :-
    forall(game(Id, Title, _, _, _, _, _, _, _), understands(Title, [likes(Id)])).
test(every_option_is_understood) :-
    forall(( slot_options(_, Options), member(O, Options) ),
           ( understand(O, M), ( M == skip -> true ; M = prefs([_]) ) )).
test(every_word_has_a_preference) :-
    forall(genre(G), ( label(G, L), understands(L, [genre(G)]) )),
    forall(vibe(V), ( label(V, L), understands(L, [vibe(V)]) )).

test(new_answer_replaces_old, P == [genre(rpg), platform(xbox)]) :-
    chat_reply("on xbox", [platform(pc), genre(rpg)], P, _).
test(change_of_mind, P == [genre(rpg), avoid(genre(horror))]) :-
    chat_reply("no horror", [genre(horror), genre(rpg)], P, _).
test(avoided_games_never_appear) :-
    recommend([genre(action), avoid(genre(shooter)), avoid(vibe(scary)), avoid(likes(hades))], 50, Recs),
    Recs = [_|_],
    forall(member(rec(_, Id, _), Recs),
           ( Id \== hades, game(Id, _, Gs, _, _, Vs, _, _, _),
             \+ memberchk(shooter, Gs), \+ memberchk(scary, Vs) )).
test(asks_for_taste_first, Recs == []) :-
    chat_reply("free on switch", [], _, reply(_, Recs, [_|_])).
test(questions_come_to_an_end, Options == []) :-
    foldl([_, P0, P]>>chat_reply("doesn't matter", P0, P, _),
          [1, 2, 3, 4, 5, 6], [genre(rpg)], P),
    chat_reply("", P, _, reply(_, [_|_], Options)).
test(json_round_trip) :-
    forall(member(P, [genre(rpg), avoid(vibe(scary)), age(12), likes(hades), skip(age)]),
           ( pref_json(P, D), atom_json_dict(Text, D, []),
             atom_json_dict(Text, Back, []), server:json_pref(Back, P) )).

:- end_tests(chat).
