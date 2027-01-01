:- module(knowledge_base,
          [ game/9, genre/1, platform/1, mode/1, vibe/1,
            difficulty/2, budget/2, related_genre/2
          ]).

/** <module> Knowledge base: the facts the recommender reasons over.

To add a game, add one game/9 fact. No rules need to change.
*/

% --- Vocabulary -----------------------------------------------------------

genre(action).     genre(adventure).  genre(rpg).     genre(shooter).
genre(strategy).   genre(simulation). genre(puzzle).  genre(platformer).
genre(roguelike).  genre(sandbox).    genre(sports).  genre(racing).
genre(horror).     genre(party).

platform(pc).  platform(playstation).  platform(xbox).
platform(switch).  platform(mobile).

mode(solo).  mode(coop).  mode(competitive).

vibe(relaxing).  vibe(story).  vibe(competitive).  vibe(creative).
vibe(exploration).  vibe(scary).  vibe(funny).  vibe(intense).

% difficulty(Name, Rank) and budget(Name, Rank) are ordered scales.
difficulty(easy, 1).  difficulty(medium, 2).  difficulty(hard, 3).
budget(free, 0).      budget(low, 1).         budget(full, 2).

% --- Genre similarity (symmetric) -----------------------------------------

related(action, adventure).      related(action, shooter).
related(action, platformer).     related(action, roguelike).
related(adventure, rpg).         related(adventure, puzzle).
related(adventure, horror).      related(strategy, simulation).
related(strategy, rpg).          related(simulation, sandbox).
related(sports, racing).         related(puzzle, platformer).
related(party, racing).          related(sandbox, adventure).

related_genre(A, B) :- related(A, B).
related_genre(A, B) :- related(B, A).

% --- Games ----------------------------------------------------------------
% game(Id, Title, Genres, Platforms, Modes, Vibes, Difficulty, Budget, MinAge)
% Budget and MinAge are approximate guides, not store prices or ratings.

game(minecraft, "Minecraft", [sandbox, adventure],
     [pc, playstation, xbox, switch, mobile], [solo, coop],
     [creative, relaxing, exploration], easy, low, 7).
game(stardew_valley, "Stardew Valley", [simulation, rpg],
     [pc, playstation, xbox, switch, mobile], [solo, coop],
     [relaxing, creative, story], easy, low, 12).
game(terraria, "Terraria", [sandbox, action, adventure],
     [pc, playstation, xbox, switch, mobile], [solo, coop],
     [creative, exploration, intense], medium, low, 12).
game(hades, "Hades", [roguelike, action],
     [pc, playstation, xbox, switch], [solo],
     [intense, story], hard, low, 12).
game(hollow_knight, "Hollow Knight", [platformer, action, adventure],
     [pc, playstation, xbox, switch], [solo],
     [exploration, intense], hard, low, 7).
game(celeste, "Celeste", [platformer],
     [pc, playstation, xbox, switch], [solo],
     [story, intense], hard, low, 7).
game(slay_the_spire, "Slay the Spire", [roguelike, strategy],
     [pc, playstation, xbox, switch, mobile], [solo],
     [intense], medium, low, 12).
game(witcher_3, "The Witcher 3: Wild Hunt", [rpg, adventure, action],
     [pc, playstation, xbox, switch], [solo],
     [story, exploration], medium, low, 18).
game(elden_ring, "Elden Ring", [rpg, action],
     [pc, playstation, xbox], [solo, coop, competitive],
     [exploration, intense], hard, full, 16).
game(baldurs_gate_3, "Baldur's Gate 3", [rpg, strategy, adventure],
     [pc, playstation, xbox], [solo, coop],
     [story, exploration, funny], medium, full, 18).
game(disco_elysium, "Disco Elysium", [rpg, adventure],
     [pc, playstation, xbox, switch], [solo],
     [story, funny], easy, low, 18).
game(zelda_botw, "The Legend of Zelda: Breath of the Wild",
     [adventure, action], [switch], [solo],
     [exploration, relaxing], medium, full, 12).
game(mario_odyssey, "Super Mario Odyssey", [platformer, adventure],
     [switch], [solo, coop],
     [funny, exploration, relaxing], easy, full, 7).
game(mario_kart_8, "Mario Kart 8 Deluxe", [racing, party],
     [switch], [solo, competitive],
     [funny, competitive], easy, full, 3).
game(animal_crossing, "Animal Crossing: New Horizons", [simulation],
     [switch], [solo, coop],
     [relaxing, creative], easy, full, 3).
game(portal_2, "Portal 2", [puzzle, adventure],
     [pc, xbox, switch], [solo, coop],
     [funny, story], medium, low, 12).
game(outer_wilds, "Outer Wilds", [adventure, puzzle],
     [pc, playstation, xbox, switch], [solo],
     [exploration, story], medium, low, 12).
game(tetris_effect, "Tetris Effect: Connected", [puzzle],
     [pc, playstation, xbox, switch], [solo, coop, competitive],
     [relaxing], medium, low, 3).
game(it_takes_two, "It Takes Two", [platformer, adventure],
     [pc, playstation, xbox, switch], [coop],
     [funny, story], medium, low, 12).
game(overcooked_2, "Overcooked! 2", [party, simulation],
     [pc, playstation, xbox, switch], [solo, coop, competitive],
     [funny, intense], medium, low, 3).
game(among_us, "Among Us", [party, strategy],
     [pc, playstation, xbox, switch, mobile], [competitive],
     [funny, competitive], easy, low, 7).
game(rocket_league, "Rocket League", [sports, racing],
     [pc, playstation, xbox, switch], [solo, coop, competitive],
     [competitive, intense], medium, free, 3).
game(ea_sports_fc, "EA Sports FC", [sports, simulation],
     [pc, playstation, xbox, switch], [solo, coop, competitive],
     [competitive], medium, full, 3).
game(forza_horizon_5, "Forza Horizon 5", [racing, simulation],
     [pc, playstation, xbox], [solo, coop, competitive],
     [relaxing, exploration], easy, full, 3).
game(fortnite, "Fortnite", [shooter, action, sandbox],
     [pc, playstation, xbox, switch, mobile], [coop, competitive],
     [competitive, creative, intense], medium, free, 12).
game(valorant, "Valorant", [shooter, strategy],
     [pc, playstation, xbox], [competitive],
     [competitive, intense], hard, free, 16).
game(overwatch_2, "Overwatch 2", [shooter, action],
     [pc, playstation, xbox, switch], [coop, competitive],
     [competitive, intense], medium, free, 12).
game(league_of_legends, "League of Legends", [strategy, action],
     [pc], [coop, competitive],
     [competitive, intense], hard, free, 12).
game(genshin_impact, "Genshin Impact", [rpg, adventure, action],
     [pc, playstation, xbox, mobile], [solo, coop],
     [exploration, story], easy, free, 12).
game(civilization_6, "Civilization VI", [strategy, simulation],
     [pc, playstation, xbox, switch, mobile], [solo, competitive],
     [relaxing, creative], medium, low, 12).
game(xcom_2, "XCOM 2", [strategy],
     [pc, playstation, xbox, switch], [solo, competitive],
     [intense], hard, low, 16).
game(the_sims_4, "The Sims 4", [simulation, sandbox],
     [pc, playstation, xbox], [solo],
     [creative, relaxing, funny], easy, free, 12).
game(resident_evil_4, "Resident Evil 4 (Remake)", [horror, action, shooter],
     [pc, playstation, xbox], [solo],
     [scary, intense, story], medium, low, 18).
game(phasmophobia, "Phasmophobia", [horror, puzzle],
     [pc, playstation, xbox], [solo, coop],
     [scary, intense], medium, low, 16).
game(red_dead_2, "Red Dead Redemption 2", [adventure, action, shooter],
     [pc, playstation, xbox], [solo, coop, competitive],
     [story, exploration], medium, full, 18).
