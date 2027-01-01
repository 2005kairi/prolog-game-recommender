:- module(ui, [ start/0, parse_choices/3, reason_text/2, label/2 ]).

/** <module> Text interface: asks the questions and explains the results. */

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(readutil)).
:- use_module(knowledge_base).
:- use_module(engine).

start :-
    format("~n=== Game Recommender ===~n"),
    format("Answer with numbers. Press Enter to skip a question.~n"),
    menu.

menu :-
    choose_one("What would you like to do?",
               [ "Get recommendations"-recommend,
                 "Find games similar to one I like"-similar,
                 "Quit"-quit
               ],
               Choice),
    (   Choice = [Action], Action \== quit
    ->  run(Action),
        menu
    ;   format("~nHave fun!~n")
    ).

run(recommend) :-
    ask_profile(Profile),
    recommend(Profile, 5, Recs),
    show(Recs).
run(similar) :-
    game_options(Options),
    choose_one("Which game do you like?", Options, Choice),
    (   Choice = [likes(Id)]
    ->  similar_games(Id, 5, Recs),
        show(Recs)
    ;   true
    ).

% --- Questions ------------------------------------------------------------

ask_profile(Profile) :-
    findall(L-platform(P), ( platform(P), label(P, L) ), Platforms),
    findall(L-mode(M), ( mode(M), label(M, L) ), Modes),
    findall(L-genre(G), ( genre(G), label(G, L) ), Genres),
    findall(L-vibe(V), ( vibe(V), label(V, L) ), Vibes),
    findall(L-difficulty(D), ( difficulty(D, _), label(D, L) ), Difficulties),
    Budgets = [ "Free games only"-budget(free),
                "Free or lower-priced"-budget(low),
                "Any price"-budget(full)
              ],
    game_options(Games),
    choose_one("Which platform do you play on?", Platforms, A1),
    choose_one("How do you want to play?", Modes, A2),
    choose_many("Which genres do you enjoy?", Genres, A3),
    choose_many("What mood are you after?", Vibes, A4),
    choose_one("How challenging should it be?", Difficulties, A5),
    choose_one("What is your budget?", Budgets, A6),
    ask_age(A7),
    choose_many("Any games here you already love?", Games, A8),
    append([A1, A2, A3, A4, A5, A6, A7, A8], Profile).

game_options(Options) :-
    findall(Title-likes(Id), game(Id, Title, _, _, _, _, _, _, _), Pairs),
    sort(1, @=<, Pairs, Options).

choose_one(Question, Options, Values) :-
    choose(Question, "Pick one: ", 1, Options, Values).
choose_many(Question, Options, Values) :-
    length(Options, Max),
    choose(Question, "Pick any, e.g. 1,3: ", Max, Options, Values).

choose(Question, Prompt, MaxPicks, Options, Values) :-
    format("~n~s~n", [Question]),
    forall(nth1(I, Options, Label-_), format("  ~d. ~s~n", [I, Label])),
    pick(Prompt, MaxPicks, Options, Values).

pick(Prompt, MaxPicks, Options, Values) :-
    read_answer(Prompt, Line),
    length(Options, Count),
    (   parse_choices(Line, Count, Indices),
        length(Indices, Picks),
        Picks =< MaxPicks
    ->  findall(V, ( member(I, Indices), nth1(I, Options, _-V) ), Values)
    ;   format("Please use numbers from 1 to ~d.~n", [Count]),
        pick(Prompt, MaxPicks, Options, Values)
    ).

ask_age(Profile) :-
    format("~nHow old is the player?~n"),
    read_age(Profile).

read_age(Profile) :-
    read_answer("Age: ", Line),
    (   Line == ""
    ->  Profile = []
    ;   number_string(Age, Line), integer(Age), between(1, 120, Age)
    ->  Profile = [age(Age)]
    ;   format("Please enter an age in years, or press Enter to skip.~n"),
        read_age(Profile)
    ).

%!  read_answer(+Prompt, -Line) is det.
%   End of input counts as an empty answer, so the program always finishes.
read_answer(Prompt, Line) :-
    format("~s", [Prompt]),
    flush_output,
    current_input(In),
    read_line_to_string(In, Raw),
    (   string(Raw)
    ->  normalize_space(string(Line), Raw)
    ;   Line = ""
    ).

%!  parse_choices(+Line, +Count, -Indices) is semidet.
%   Parses "1, 3 4" into [1,3,4]. Fails on anything outside 1..Count.
parse_choices(Line, Count, Indices) :-
    split_string(Line, ", ", ", ", Parts),
    exclude(==(""), Parts, Tokens),
    maplist(parse_index(Count), Tokens, Parsed),
    list_to_set(Parsed, Indices).

parse_index(Count, Token, Index) :-
    number_string(Index, Token),
    integer(Index),
    between(1, Count, Index).

% --- Results --------------------------------------------------------------

show([]) :-
    format("~nNo matches. Try choosing some genres or moods, or relaxing a limit.~n").
show([R|Rs]) :-
    format("~nRecommended for you:~n"),
    forall(nth1(I, [R|Rs], Rec), show_rec(I, Rec)).

show_rec(I, rec(Score, Id, Reasons)) :-
    game(Id, Title, _, _, _, _, _, _, _),
    format("~n~d. ~s (~d% match)~n", [I, Title, Score]),
    forall(member(Reason, Reasons),
           ( reason_text(Reason, Text), format("   - ~s~n", [Text]) )).

%!  reason_text(+Reason, -Text) is det.
reason_text(genre(G), Text) :-
    label(G, L), format(string(Text), "Genre you like: ~s", [L]).
reason_text(related_genre(Has, Want), Text) :-
    label(Has, H), label(Want, W),
    format(string(Text), "~s is close to ~s", [H, W]).
reason_text(vibe(V), Text) :-
    label(V, L), format(string(Text), "Mood you want: ~s", [L]).
reason_text(difficulty(D), Text) :-
    label(D, L), format(string(Text), "Suitable difficulty: ~s", [L]).
reason_text(similar_to(Id), Text) :-
    game(Id, Title, _, _, _, _, _, _, _),
    format(string(Text), "Similar to ~s", [Title]).

label(pc, "PC") :- !.
label(rpg, "RPG") :- !.
label(playstation, "PlayStation") :- !.
label(switch, "Nintendo Switch") :- !.
label(coop, "Co-op") :- !.
label(Atom, Label) :-
    sub_atom(Atom, 0, 1, _, First),
    sub_atom(Atom, 1, _, 0, Rest),
    upcase_atom(First, Upper),
    string_concat(Upper, Rest, Label).
