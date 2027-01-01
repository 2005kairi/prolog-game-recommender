:- module(server, [ serve/0, pref_json/2 ]).

/** <module> Local web server for the chat page. Reachable from this PC only. */

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_files)).
:- use_module(library(www_browser)).
:- use_module(library(apply)).
:- use_module(library(lists)).
:- use_module(knowledge_base).
:- use_module(chat).
:- use_module(ui, [reason_text/2]).

:- prolog_load_context(directory, Dir),
   atom_concat(Dir, '/../web', Web),
   absolute_file_name(Web, Abs),
   assertz(web_dir(Abs)).

:- http_handler(root(.), page, []).
:- http_handler(root('api/chat'), chat, [method(post)]).

page(Request) :-
    web_dir(Dir),
    http_reply_from_files(Dir, [indexes(['index.html'])], [path_info('/')|Request]).

%!  serve is det.
%   Starts on port 8000, or any free port when 8000 is taken.
serve :-
    (   catch(start(8000), _, fail) -> Port = 8000 ; start(Port) ),
    format(atom(URL), 'http://localhost:~w/', [Port]),
    format("~nGame chat is running at ~w~nPress Ctrl+C to stop.~n", [URL]),
    flush_output,
    (   getenv('NO_BROWSER', _) -> true
    ;   catch(www_open_url(URL), _, true)
    ),
    thread_get_message(stop).

start(Port) :-
    http_server(http_dispatch, [port(localhost:Port), silent(true)]).

chat(Request) :-
    http_read_json_dict(Request, In),
    (   is_dict(In),
        get_dict(message, In, Message), string(Message),
        string_length(Message, Len), Len =< 500,
        get_dict(profile, In, Json), is_list(Json),
        maplist(json_pref, Json, Profile0)
    ->  chat_reply(Message, Profile0, Profile, reply(Text, Recs, Options)),
        maplist(pref_json, Profile, Prefs),
        maplist(rec_json, Recs, Games),
        reply_json_dict(_{text:Text, profile:Prefs, games:Games, options:Options})
    ;   reply_json_dict(_{error:"Invalid request"}, [status(400)])
    ).

rec_json(rec(Score, Id, Reasons), _{title:Title, score:Score, reasons:Texts}) :-
    game(Id, Title, _, _, _, _, _, _, _),
    maplist(reason_text, Reasons, Texts).

%!  pref_json(+Pref, -Dict) is det.
pref_json(Pref, _{kind:Kind, value:Value, avoid:Avoid, label:Label}) :-
    (   Pref = avoid(Inner) -> Avoid = true ; Inner = Pref, Avoid = false ),
    Inner =.. [Kind, Value],
    (   pref_label(Pref, Label) -> true ; Label = "" ).

% Rebuild a preference sent by the page, accepting known values only.
json_pref(Dict, Pref) :-
    is_dict(Dict),
    _{kind:Kind, value:Value, avoid:Avoid} :< Dict,
    known(Kind, Value, Inner),
    (   Avoid == true -> Pref = avoid(Inner) ; Pref = Inner ), !.

known("age", Age, age(Age)) :- integer(Age), between(1, 120, Age).
known(Kind, Value, Pref) :-
    string(Value),
    known_value(Name, Atom),
    atom_string(Name, Kind),
    atom_string(Atom, Value),
    Pref =.. [Name, Atom].

known_value(genre, X) :- genre(X).
known_value(vibe, X) :- vibe(X).
known_value(platform, X) :- platform(X).
known_value(mode, X) :- mode(X).
known_value(difficulty, X) :- difficulty(X, _).
known_value(budget, X) :- budget(X, _).
known_value(likes, X) :- game(X, _, _, _, _, _, _, _, _).
known_value(skip, X) :- member(X, [platform, mode, vibe, difficulty, budget, age]).
