:- module(engine,
          [ recommend/3, eligible/2, match_score/4, similarity/3, similar_games/3 ]).

/** <module> Inference engine

A profile is a list of any of these terms (leave out what does not matter):

    platform(P)  mode(M)  budget(B)  age(Years)      hard limits
    avoid(X)     X is genre(G), vibe(V) or likes(Id)  hard limit
    genre(G)     vibe(V)  difficulty(D)  likes(Id)   scored preferences

genre/1, vibe/1 and likes/1 may appear more than once.

Step 1, eligible/2, removes games that break a hard limit.
Step 2, match_score/4, scores the rest from 0 to 100 and keeps the reasons.
*/

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(knowledge_base).

%!  recommend(+Profile, +N, -Recs) is det.
%   Recs is at most N terms rec(Score, Id, Reasons), best match first.
recommend(Profile, N, Recs) :-
    findall(rec(Score, Id, Reasons),
            ( eligible(Profile, Id),
              match_score(Profile, Id, Score, Reasons),
              Score > 0
            ),
            Found),
    best(N, Found, Recs).

best(N, Found, Best) :-
    sort(2, @<, Found, ById),          % ties are broken by id
    sort(1, @>=, ById, Ranked),
    length(Ranked, Len),
    Take is min(N, Len),
    length(Best, Take),
    append(Best, _, Ranked).

% --- Step 1: hard limits --------------------------------------------------

%!  eligible(+Profile, ?Id) is nondet.
eligible(Profile, Id) :-
    game(Id, _, _, _, _, _, _, _, _),
    \+ memberchk(likes(Id), Profile),  % the player already knows it
    \+ ( member(Limit, Profile), violates(Limit, Id) ).

violates(platform(P), Id) :-
    game(Id, _, _, Platforms, _, _, _, _, _),
    \+ memberchk(P, Platforms).
violates(mode(M), Id) :-
    game(Id, _, _, _, Modes, _, _, _, _),
    \+ memberchk(M, Modes).
violates(budget(Max), Id) :-
    game(Id, _, _, _, _, _, _, Cost, _),
    budget(Max, MaxRank),
    budget(Cost, CostRank),
    CostRank > MaxRank.
violates(age(Age), Id) :-
    game(Id, _, _, _, _, _, _, _, MinAge),
    Age < MinAge.
violates(avoid(genre(G)), Id) :-
    game(Id, _, Genres, _, _, _, _, _, _),
    memberchk(G, Genres).
violates(avoid(vibe(V)), Id) :-
    game(Id, _, _, _, _, Vibes, _, _, _),
    memberchk(V, Vibes).
violates(avoid(likes(Id)), Id).

% --- Step 2: scoring ------------------------------------------------------

%!  match_score(+Profile, +Id, -Score, -Reasons) is det.
%   Score is points earned as a percentage of the points available.
match_score(Profile, Id, Score, Reasons) :-
    findall(points(Max, Got, Reason),
            ( member(Pref, Profile), judge(Pref, Id, Max, Got, Reason) ),
            Points),
    foldl(add_points, Points, 0-0, Max-Got),
    (   Max =:= 0
    ->  Score = 0
    ;   Score is round(100 * Got / Max)
    ),
    findall(Reason, ( member(points(_, G, Reason), Points), G > 0 ), Reasons).

add_points(points(M, G, _), M0-G0, M1-G1) :-
    M1 is M0 + M,
    G1 is G0 + G.

%!  judge(+Preference, +Id, -Max, -Got, -Reason) is semidet.
%   Fails for hard limits, which carry no points.
judge(genre(G), Id, 5, Got, Reason) :-
    game(Id, _, Genres, _, _, _, _, _, _),
    (   memberchk(G, Genres)
    ->  Got = 5, Reason = genre(G)
    ;   member(Other, Genres), related_genre(G, Other)
    ->  Got = 2, Reason = related_genre(Other, G)
    ;   Got = 0, Reason = none
    ).
judge(vibe(V), Id, 3, Got, Reason) :-
    game(Id, _, _, _, _, Vibes, _, _, _),
    (   memberchk(V, Vibes)
    ->  Got = 3, Reason = vibe(V)
    ;   Got = 0, Reason = none
    ).
judge(difficulty(Want), Id, 2, Got, difficulty(Has)) :-
    game(Id, _, _, _, _, _, Has, _, _),
    difficulty(Want, WantRank),
    difficulty(Has, HasRank),
    Got is 2 - abs(WantRank - HasRank).
judge(likes(Liked), Id, 4, Got, similar_to(Liked)) :-
    similarity(Liked, Id, Similarity),
    Got is 4 * Similarity.

% --- Similarity between games ---------------------------------------------

%!  similarity(+IdA, +IdB, -S) is semidet.
%   Jaccard similarity (0 to 1) over the genres and vibes of two games.
similarity(A, B, S) :-
    features(A, FA),
    features(B, FB),
    intersection(FA, FB, Shared),
    union(FA, FB, All),
    length(Shared, NShared),
    length(All, NAll),
    S is NShared / NAll.

features(Id, Features) :-
    game(Id, _, Genres, _, _, Vibes, _, _, _),
    findall(genre(G), member(G, Genres), Gs),
    findall(vibe(V), member(V, Vibes), Vs),
    append(Gs, Vs, Features).

%!  similar_games(+Id, +N, -Recs) is det.
similar_games(Id, N, Recs) :-
    recommend([likes(Id)], N, Recs).
