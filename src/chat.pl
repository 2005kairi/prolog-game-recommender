:- module(chat, [ understand/2, chat_reply/4, slot_options/2, pref_label/2 ]).

/** <module> Chatbot: turns free text into preferences and writes the replies.

The conversation state is just the profile (see engine.pl) plus skip(Slot)
for questions the player does not care about. Nothing is stored here.
*/

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(knowledge_base).
:- use_module(engine).
:- use_module(ui, [label/2]).

% --- Conversation ---------------------------------------------------------

%!  chat_reply(+Message, +Profile0, -Profile, -Reply) is det.
%   Reply is reply(Text, Recs, Options). Options are quick answers to click.
chat_reply(Message, P0, P, reply(Text, Recs, Options)) :-
    understand(Message, Meaning),
    respond(Meaning, P0, P, Text, Recs, Options).

respond(prefs(New), P0, P, Text, Recs, Options) :-
    foldl(update, New, P0, P),
    advise(P, 3, Text, Recs, Options).
respond(more, P, P, Text, Recs, Options) :-
    advise(P, 10, Text, Recs, Options).
respond(refresh, P, P, Text, Recs, Options) :-
    advise(P, 3, Text, Recs, Options).
respond(reset, _, [], "Okay, starting fresh. What kind of games do you enjoy?",
        [], Options) :-
    slot_options(taste, Options).
respond(skip, P0, P, Text, Recs, Options) :-
    (   next_slot(P0, Slot), Slot \== taste
    ->  P = [skip(Slot)|P0],
        advise(P, 3, Text, Recs, Options)
    ;   P = P0,
        advise(P, 3, Text, Recs, Options)
    ).
respond(greeting, P, P, Text, [], Options) :-
    Text = "Hi! Tell me what you feel like playing, or pick something below.",
    slot_options(taste, Options).
respond(unknown, P, P, Text, [], Options) :-
    Text = "Sorry, I didn't catch that. Try a genre, a mood, a platform or a game you like, for example \"a relaxing game for Switch\".",
    (   next_slot(P, Slot) -> slot_options(Slot, Options) ; Options = [] ).

advise(P, _, Text, [], Options) :-
    needs_taste(P), !,
    Text = "What do you enjoy? I need at least one genre, mood or favourite game to go on.",
    slot_options(taste, Options).
advise(P, N, Text, Recs, Options) :-
    recommend(P, N, Recs),
    (   Recs == []
    ->  Text = "Nothing in my list fits all of that. Try removing one of your preferences above.",
        Options = []
    ;   next_slot(P, Slot)
    ->  question(Slot, Question),
        string_concat("Here's what I'd suggest. ", Question, Text),
        slot_options(Slot, Options)
    ;   Text = "Here are my best matches for everything you told me.",
        Options = []
    ).

needs_taste(P) :-
    \+ ( member(X, P), taste(X) ).

taste(genre(_)).
taste(vibe(_)).
taste(likes(_)).

%!  next_slot(+Profile, -Slot) is semidet.
%   The first question that is neither answered nor skipped.
next_slot(P, taste) :- needs_taste(P), !.
next_slot(P, Slot) :-
    member(Slot, [platform, mode, vibe, difficulty, budget, age]),
    Answer =.. [Slot, _],
    \+ memberchk(Answer, P),
    \+ memberchk(skip(Slot), P), !.

question(platform, "To narrow it down, what do you play on?").
question(mode, "Do you want to play solo, co-op or against others?").
question(vibe, "What mood are you after?").
question(difficulty, "How challenging should it be?").
question(budget, "What's your budget?").
question(age, "How old is the player?").

%!  slot_options(?Slot, -Options) is nondet.
%   Every option is a message the chatbot understands.
slot_options(taste, ["RPG", "Adventure", "Puzzle", "Shooter", "Strategy",
                     "Relaxing", "Story", "Funny"]).
slot_options(platform, ["PC", "PlayStation", "Xbox", "Nintendo Switch",
                        "Mobile", "Doesn't matter"]).
slot_options(mode, ["Solo", "Co-op", "Versus", "Doesn't matter"]).
slot_options(vibe, Options) :-
    findall(L, ( vibe(V), label(V, L) ), Ls),
    append(Ls, ["Doesn't matter"], Options).
slot_options(difficulty, ["Easy", "Medium", "Hard", "Doesn't matter"]).
slot_options(budget, ["Free only", "Low budget", "Any price"]).
slot_options(age, ["Age 7", "Age 12", "Age 16", "Age 18", "Doesn't matter"]).

% --- Updating the profile -------------------------------------------------

%!  update(+Pref, +Profile0, -Profile) is det.
%   A new answer replaces whatever it contradicts.
update(New, P0, P) :-
    exclude(replaced_by(New), P0, P1),
    append(P1, [New], P).

replaced_by(New, New) :- !.
replaced_by(avoid(X), X) :- !.
replaced_by(X, avoid(X)) :- !.
replaced_by(New, Old) :-
    functor(New, Name, 1),
    functor(Old, Name, 1),
    memberchk(Name, [platform, mode, difficulty, budget, age]).

% --- Understanding text ---------------------------------------------------

%!  understand(+Message, -Meaning) is det.
%   Meaning is prefs(List), more, reset, refresh, skip, greeting or unknown.
understand(Message, Meaning) :-
    words(Message, Words),
    exclude(==("."), Words, Plain),
    (   Plain == []                          -> Meaning = refresh
    ;   says(Plain, reset)                   -> Meaning = reset
    ;   Plain = [W], age_word(W, Age)        -> Meaning = prefs([age(Age)])
    ;   scan(Words, yes, Prefs), Prefs \== [] -> Meaning = prefs(Prefs)
    ;   member(M, [skip, more, greeting]), says(Plain, M) -> Meaning = M
    ;   Meaning = unknown
    ).

says(Words, Intent) :-
    intent(Intent, Phrases),
    member(Phrase, Phrases),
    split_string(Phrase, " ", "", Ps),
    append(_, Rest, Words),
    append(Ps, _, Rest), !.

intent(reset, ["start over", "reset", "restart", "start again", "new search"]).
intent(more, ["more", "others", "other games", "something else"]).
intent(skip, ["doesnt matter", "dont care", "dont mind", "no preference",
              "not sure", "dont know", "skip", "any", "anything", "whatever"]).
intent(greeting, ["hi", "hello", "hey", "help", "salam", "good morning",
                  "good evening"]).

%!  words(+Text, -Words) is det.
%   Lowercase words; sentence ends become ".", apostrophes disappear.
words(Text, Words) :-
    string_lower(Text, Lower),
    string_chars(Lower, Chars0),
    exclude([C]>>memberchk(C, ['\'', '\u2019']), Chars0, Chars1),
    maplist(clean_char, Chars1, Parts),
    atomics_to_string(Parts, Clean),
    split_string(Clean, " ", " ", Split),
    exclude(==(""), Split, Words).

clean_char(C, C)     :- char_type(C, alnum), !.
clean_char(C, " . ") :- memberchk(C, ['.', '!', '?', ';', '\n']), !.
clean_char(_, " ").

%!  scan(+Words, +Wanted, -Prefs) is det.
%   Wanted is yes, or no after a negation such as "not" or "without".
scan([], _, []).
scan(Words, Wanted, Prefs) :-
    (   age_phrase(Words, Age, Rest)
    ->  Prefs = [age(Age)|More], scan(Rest, Wanted, More)
    ;   longest_phrase(Words, Pref, Rest)
    ->  wanted(Wanted, Pref, Found),
        append(Found, More, Prefs),
        scan(Rest, Wanted, More)
    ;   Words = [N, V|Rest], negation(N), positive(V)   % "don't like"
    ->  scan(Rest, no, Prefs)
    ;   Words = [W|Rest],
        (   negation(W) -> Next = no
        ;   ( positive(W) ; W == "." ) -> Next = yes
        ;   Next = Wanted
        ),
        scan(Rest, Next, Prefs)
    ), !.

wanted(yes, Pref, [Pref]).
wanted(no, Pref, Found) :-
    (   taste(Pref) -> Found = [avoid(Pref)] ; Found = [] ).

negation(W) :-
    memberchk(W, ["no", "not", "dont", "hate", "avoid", "without", "never",
                  "except", "dislike", "nothing", "isnt", "cant"]).
positive(W) :-
    memberchk(W, ["but", "want", "like", "love", "enjoy", "prefer", "just",
                  "something", "maybe", "instead"]).

age_phrase(["i", "am", W|Rest], Age, Rest) :- age_word(W, Age).
age_phrase([I, W|Rest], Age, Rest) :-
    memberchk(I, ["im", "age", "aged"]), age_word(W, Age).
age_phrase([W, Y|Rest0], Age, Rest) :-
    memberchk(Y, ["year", "years", "yo", "yr", "yrs"]),
    age_word(W, Age),
    ( Rest0 = ["old"|Rest] -> true ; Rest = Rest0 ).

age_word(W, Age) :-
    catch(number_string(Age, W), _, fail),
    integer(Age),
    between(1, 120, Age).

longest_phrase(Words, Pref, Rest) :-
    findall(Len-(P-R),
            ( phrase_words(Ps, P), starts_with(Ps, Words, R), length(Ps, Len) ),
            Matches),
    Matches = [_|_],
    sort(1, @>=, Matches, [_-(Pref-Rest)|_]).

starts_with([], Rest, Rest).
starts_with([P|Ps], [W|Ws], Rest) :-
    ( W == P -> true ; string_concat(P, "s", W) ),   % accept plurals
    starts_with(Ps, Ws, Rest).

phrase_words(Words, Pref) :-
    means(Pref, Phrases),
    member(Phrase, Phrases),
    split_string(Phrase, " ", "", Words).
phrase_words(Words, likes(Id)) :-
    game(Id, Title, _, _, _, _, _, _, _),
    ( Name = Title ; split_string(Title, ":", " ", [Name, _]) ),
    words(Name, Ws),
    exclude(==("."), Ws, Words).

% --- Vocabulary -----------------------------------------------------------
% means(Preference, Phrases): write phrases in lowercase, no punctuation.

means(genre(action), ["action", "fighting"]).
means(genre(adventure), ["adventure"]).
means(genre(rpg), ["rpg", "role playing", "roleplaying"]).
means(genre(shooter), ["shooter", "shooting", "fps"]).
means(genre(strategy), ["strategy", "strategic", "tactical", "tactics"]).
means(genre(simulation), ["simulation", "simulator", "farming", "management"]).
means(genre(puzzle), ["puzzle", "brain teaser"]).
means(genre(platformer), ["platformer", "platforming"]).
means(genre(roguelike), ["roguelike", "roguelite", "rogue like"]).
means(genre(sandbox), ["sandbox", "survival"]).
means(genre(sports), ["sports", "sport", "sporty", "football", "soccer"]).
means(genre(racing), ["racing", "race", "car", "driving"]).
means(genre(horror), ["horror"]).
means(genre(party), ["party"]).

means(platform(pc), ["pc", "computer", "laptop", "steam", "windows"]).
means(platform(playstation), ["playstation", "ps4", "ps5", "playstation 5",
                              "playstation 4"]).
means(platform(xbox), ["xbox"]).
means(platform(switch), ["switch", "nintendo switch", "nintendo"]).
means(platform(mobile), ["mobile", "phone", "iphone", "android", "ipad",
                         "tablet"]).

means(mode(solo), ["solo", "single player", "singleplayer", "alone",
                   "by myself", "on my own"]).
means(mode(coop), ["co op", "coop", "cooperative", "with friends",
                   "with a friend", "with my friends", "with my friend",
                   "together", "multiplayer"]).
means(mode(competitive), ["versus", "pvp", "against others",
                          "against other people", "against friends"]).

means(vibe(relaxing), ["relaxing", "relaxed", "relax", "chill", "cozy",
                       "cosy", "calm", "peaceful"]).
means(vibe(story), ["story", "stories", "narrative", "plot", "emotional"]).
means(vibe(competitive), ["competitive", "ranked", "esports"]).
means(vibe(creative), ["creative", "building", "build", "crafting"]).
means(vibe(exploration), ["exploration", "exploring", "explore",
                          "open world"]).
means(vibe(scary), ["scary", "creepy", "spooky"]).
means(vibe(funny), ["funny", "comedy", "humor", "silly"]).
means(vibe(intense), ["intense", "fast paced", "exciting", "adrenaline"]).

means(difficulty(easy), ["easy", "beginner", "casual", "simple",
                         "not hard", "not difficult"]).
means(difficulty(medium), ["medium", "moderate", "not too hard",
                           "not too easy", "not too difficult"]).
means(difficulty(hard), ["hard", "difficult", "challenging", "challenge",
                         "not easy"]).

means(budget(free), ["free", "free only", "free to play", "no money"]).
means(budget(low), ["cheap", "low budget", "inexpensive", "affordable",
                    "not expensive", "not too expensive"]).
means(budget(full), ["any price", "any budget", "expensive"]).

means(age(7), ["for kids", "kid friendly", "family friendly",
               "for children"]).

means(likes(witcher_3), ["witcher", "witcher 3", "the witcher",
                         "the witcher 3"]).
means(likes(zelda_botw), ["zelda", "botw", "breath of the wild"]).
means(likes(mario_kart_8), ["mario kart"]).
means(likes(mario_odyssey), ["mario", "super mario"]).
means(likes(baldurs_gate_3), ["baldurs gate", "bg3"]).
means(likes(stardew_valley), ["stardew"]).
means(likes(portal_2), ["portal"]).
means(likes(overcooked_2), ["overcooked"]).
means(likes(overwatch_2), ["overwatch"]).
means(likes(forza_horizon_5), ["forza", "forza horizon"]).
means(likes(civilization_6), ["civilization", "civ", "civ 6"]).
means(likes(league_of_legends), ["lol", "league"]).
means(likes(ea_sports_fc), ["fifa", "ea fc", "fc 25", "fc 26"]).
means(likes(genshin_impact), ["genshin"]).
means(likes(the_sims_4), ["sims", "the sims", "sims 4"]).
means(likes(resident_evil_4), ["resident evil", "resident evil 4"]).
means(likes(red_dead_2), ["red dead", "red dead redemption", "rdr2"]).
means(likes(tetris_effect), ["tetris"]).
means(likes(xcom_2), ["xcom"]).

% --- Labels shown to the player -------------------------------------------

%!  pref_label(+Pref, -Label) is semidet.
pref_label(avoid(X), L) :- !, pref_label(X, L0), string_concat("No ", L0, L).
pref_label(age(A), L) :- !, format(string(L), "Age ~d", [A]).
pref_label(likes(Id), L) :- !,
    game(Id, Title, _, _, _, _, _, _, _), string_concat("Like ", Title, L).
pref_label(mode(competitive), "Versus") :- !.
pref_label(budget(free), "Free only") :- !.
pref_label(budget(low), "Low budget") :- !.
pref_label(budget(full), "Any price") :- !.
pref_label(Pref, L) :-
    Pref =.. [Kind, Value],
    memberchk(Kind, [platform, mode, genre, vibe, difficulty]),
    label(Value, L).
