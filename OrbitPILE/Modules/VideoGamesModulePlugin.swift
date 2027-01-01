import Foundation

struct VideoGamesModulePlugin: RatingModulePlugin {
    static let moduleID = "games"

    let id = VideoGamesModulePlugin.moduleID
    let displayName = "Video Games"
    let shortName = "Games"
    let systemName = "CAWPILE"
    let sfSymbol = "gamecontroller"
    let tagline = "Rate games step by step using the 7-track CAWPILE method."
    let itemNounSingular = "game"
    let itemNounPlural = "games"
    let creatorLabel = "Studio"
    let enabledByDefault = false
    let supportsManualAdd = true
    let plannedServiceNames = ["Steam", "Backloggd", "HowLongToBeat"]
    let defaultVariantID = "story"

    let variants: [RatingVariantDefinition] = [
        RatingVariantDefinition(
            id: "story",
            displayName: "Story",
            shortName: "Story",
            criteria: Self.storyCriteria
        ),
        RatingVariantDefinition(
            id: "replay",
            displayName: "Replay",
            shortName: "Replay",
            criteria: Self.replayCriteria
        ),
    ]

    func sampleItems() -> [MediaItem] {
        let ratedScores: [String: Int] = ["c": 8, "a": 9, "w": 8, "p": 9, "i": 9, "l": 8, "e": 9]
        let ratedCriteria = Self.storyCriteria
        let computedScore = RatingEngine.score(for: ratedScores, criteria: ratedCriteria)
        let computedStars = RatingEngine.stars(for: computedScore)

        return [
            MediaItem(
                id: "game-signal-valley",
                moduleID: id,
                title: "Signal Valley",
                subtitle: "Northpine Interactive",
                metadataChips: ["18 hr", "PC"],
                completedOn: "2026-12-26",
                mediaKindSymbol: "gamecontroller.fill",
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#E0523E",
                    baseHex: "#28665A",
                    accentHex: "#E9D9A9",
                    inkHex: "#F7F5EE",
                    badgeText: "Indie"
                )
            ),
            MediaItem(
                id: "game-iron-orchard",
                moduleID: id,
                title: "Iron Orchard",
                subtitle: "Studio Kestrel",
                metadataChips: ["26 hr", "Console"],
                completedOn: "2026-12-19",
                mediaKindSymbol: "gamecontroller.fill",
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#1F4E8C",
                    baseHex: "#B56A2B",
                    accentHex: "#F6E5B8",
                    inkHex: "#FFFDF8",
                    badgeText: "RPG"
                )
            ),
            MediaItem(
                id: "game-drift-relay",
                moduleID: id,
                title: "Drift Relay",
                subtitle: "Paperlamp Games",
                metadataChips: ["11 hr", "Switch"],
                completedOn: "2026-12-10",
                mediaKindSymbol: "gamecontroller.fill",
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#D9961A",
                    baseHex: "#2E3557",
                    accentHex: "#F2A68D",
                    inkHex: "#F7F3EB",
                    badgeText: "Arcade"
                )
            ),
            MediaItem(
                id: "game-lantern-coast",
                moduleID: id,
                title: "Lantern Coast",
                subtitle: "Harbor Bell Studio",
                metadataChips: ["22 hr", "PC"],
                completedOn: "2026-11-24",
                mediaKindSymbol: "gamecontroller.fill",
                existingStars: computedStars,
                rating: ModuleRating(
                    moduleID: id,
                    variantID: "story",
                    scores: ratedScores,
                    score: computedScore,
                    stars: computedStars
                ),
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#28665A",
                    baseHex: "#1F4E8C",
                    accentHex: "#CBE0F5",
                    inkHex: "#F7F9FC",
                    badgeText: "Adventure"
                )
            ),
        ]
    }

    func initialSeedDraft() -> ModuleDraft? {
        ModuleDraft(
            moduleID: id,
            itemID: "game-signal-valley",
            itemTitle: "Signal Valley",
            variantID: "story",
            scores: ["c": 9, "a": 8, "w": 9],
            currentCriterionID: "p",
            updatedAt: Date()
        )
    }

    // MARK: - Story CAWPILE Criteria (Games)

    private static let storyCriteria: [RatingCriterion] = [
        RatingCriterion(
            id: "c",
            code: "C",
            name: "Characters",
            sfSymbol: "person.2.fill",
            shortPrompt: "Did the cast feel memorable and real?",
            plainExplanation: "Think about protagonists, companions, voice work, and how much you cared about the people sharing your playthrough.",
            notToOverthink: "A silent protagonist or expressive robot companion counts just as much as a huge RPG party.",
            reflectionQuestions: [
                "Did at least one character stick with you after turning the game off?",
                "Did companions feel distinct instead of interchangeable?",
                "Did their actions match who they were written to be?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Flat or forgettable", subtitle: "Hard to care who was who"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Likable enough", subtitle: "Enjoyed a few, forgot the rest"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Memorable cast", subtitle: "Genuinely miss them already"),
            ],
            scoreAnchors: [
                1: "Nobody stood out. I barely remember a single character.",
                2: "Cast felt like quest dispensers with thin personality.",
                3: "Lots of clichés or wooden voice acting.",
                4: "One brief spark, mostly forgettable or grating.",
                5: "Okay cast that did their jobs fine.",
                6: "A couple of standout characters carried lighter roles.",
                7: "Cared about the main crew and enjoyed their banter.",
                8: "Distinct personalities, real flaws, and great chemistry.",
                9: "Rich, heartfelt cast that stayed with me afterward.",
                10: "Favorite game cast in years. Felt like saying goodbye to friends.",
            ]
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Atmosphere",
            sfSymbol: "sparkles",
            shortPrompt: "Did the art, audio, and world draw you in?",
            plainExplanation: "Covers art direction, music, sound effects, lighting, and how good it felt just to stand around inside the game's world.",
            notToOverthink: "Stylized pixel art or cozy lo-fi audio can easily earn a 10 over realism.",
            reflectionQuestions: [
                "Did areas feel distinct, readable, and easy to sink into?",
                "Are any soundtrack themes still stuck in your head?",
                "Did sound effects make actions feel crisp and satisfying?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Bland or cluttered", subtitle: "Hard to read or flat audio"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Nice vibes", subtitle: "Clean art and pleasant sound"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Stunning world", subtitle: "Easy to get completely lost in"),
            ],
            scoreAnchors: [
                1: "Cluttered visuals or harsh loops made me mute it.",
                2: "Flat art and thin audio with little personality.",
                3: "Repetitive zones that blended together quickly.",
                4: "Cute ideas weighed down by messy readability.",
                5: "Clean, functional look and pleasant enough music.",
                6: "Attractive world with a few standout tracks.",
                7: "Cohesive art direction and strong soundtrack.",
                8: "Memorable environments and punchy audio design.",
                9: "Gorgeous art and music I already added to a playlist.",
                10: "Unforgettable visual and audio identity start to finish.",
            ]
        ),
        RatingCriterion(
            id: "w",
            code: "W",
            name: "Writing",
            sfSymbol: "text.book.closed.fill",
            shortPrompt: "Did the dialogue, lore, and themes land?",
            plainExplanation: "Includes dialogue, humor, world-building notes, journals, and emotional storytelling. Short, punchy writing counts when it matches the vibe.",
            notToOverthink: "Environmental storytelling with minimal text still counts as strong writing.",
            reflectionQuestions: [
                "Did dialogue feel crisp instead of bloated?",
                "Did you actually want to read optional notes or talk to NPCs?",
                "Did the themes or humor click with you?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Skipped text", subtitle: "Bloated or clunky lines"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Solid script", subtitle: "Clear and pleasant to read"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Sharp writing", subtitle: "Loved the voice and themes"),
            ],
            scoreAnchors: [
                1: "Wanted to skip every single cutscene and text box.",
                2: "Awkward phrasing or bloated walls of text.",
                3: "Thin excuse to point me to the next waypoint.",
                4: "Good premise, uneven dialogue or clunky lore dumps.",
                5: "Clean, serviceable script that kept things moving.",
                6: "Several funny, warm, or clever lines stood out.",
                7: "Well written story that added real emotional weight.",
                8: "Sharp dialogue and rich lore I stopped to explore.",
                9: "Genuinely moving writing that lingered afterward.",
                10: "Loved reading every line. Favorite game script in ages.",
            ]
        ),
        RatingCriterion(
            id: "p",
            code: "P",
            name: "Play & Pacing",
            sfSymbol: "gamecontroller.fill",
            shortPrompt: "Did it feel good to play and respect your time?",
            plainExplanation: "Combines controls, moment-to-moment game feel, level flow, and whether the campaign stayed brisk instead of dragging with filler.",
            notToOverthink: "Simple two-button mechanics and helpful checkpoints deserve real credit.",
            reflectionQuestions: [
                "Did controls feel responsive and natural?",
                "Did checkpoints, fast travel, and pacing feel fair?",
                "Did it finish before wearing out its welcome?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Clunky or padded", subtitle: "Stiff feel or too much filler"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly smooth", subtitle: "Fun with one slow stretch"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Crisp and brisk", subtitle: "Felt great and respected time"),
            ],
            scoreAnchors: [
                1: "Stiff controls and exhausting filler throughout.",
                2: "Floaty mechanics or heavy grind drowned out the fun.",
                3: "Core loop grew repetitive long before the ending.",
                4: "Workable controls, uneven pacing or rough middle.",
                5: "Standard feel and length that got the job done.",
                6: "Smooth to play with one slow chapter or detour.",
                7: "Satisfying controls and respectful, steady pacing.",
                8: "Tight, snappy mechanics and a well-shaped campaign.",
                9: "Rewarding to play with zero wasted hours.",
                10: "Best-in-class feel and pacing from opening to credits.",
            ]
        ),
        RatingCriterion(
            id: "i",
            code: "I",
            name: "Intrigue",
            sfSymbol: "flame",
            shortPrompt: "Did you keep wanting one more session?",
            plainExplanation: "Intrigue covers curiosity and pull: mystery, story hooks, cool upgrades, or just looking forward to booting it up after a long day.",
            notToOverthink: "A cozy game you happily returned to every evening still scores high.",
            reflectionQuestions: [
                "Did you think about what to try next between sessions?",
                "Was it easy to pick back up after a day or two off?",
                "Did you catch yourself playing past your planned stopping time?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Hard to boot up", subtitle: "Lost momentum early"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Steady pull", subtitle: "Fun once I launched it"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Hard to stop", subtitle: "Kept playing one more quest"),
            ],
            scoreAnchors: [
                1: "Felt like a chore every time I launched it.",
                2: "Rushed the ending just to clear my backlog.",
                3: "Had to force myself back after breaks.",
                4: "Mild curiosity here and there, easy to drop.",
                5: "Pleasant while open, low urge to jump back in.",
                6: "Picked up nicely once the map opened.",
                7: "Looked forward to playing most evenings.",
                8: "Strong hook. Regularly played past my timer.",
                9: "Kept thinking about it between sessions.",
                10: "Completely hooked. Stayed up way too late playing.",
            ]
        ),
        RatingCriterion(
            id: "l",
            code: "L",
            name: "Logic",
            sfSymbol: "puzzlepiece",
            shortPrompt: "Did rules, puzzles, and UI make sense?",
            plainExplanation: "Logic means fairness and clarity: readable UI, consistent rules, smart puzzles, clear goals, and world logic that plays fair.",
            notToOverthink: "Having to glance up one hint does not need to ruin a high score.",
            reflectionQuestions: [
                "Were goals and mechanics clear without constant wikis?",
                "Did puzzles, combat, or systems follow consistent rules?",
                "Did the ending and story twists feel earned?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Confusing or unfair", subtitle: "Unclear cues or broken rules"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly fair", subtitle: "One or two frustrating spots"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Clever and clear", subtitle: "Everything clicked cleanly"),
            ],
            scoreAnchors: [
                1: "Confusing UI, unfair spikes, or broken systems.",
                2: "Constant guesswork and contradictory mechanics.",
                3: "Kept needing outside guides for unclear objectives.",
                4: "Rough edges or obtuse puzzles slowed me down.",
                5: "A few wobbly rules, manageable enough overall.",
                6: "Mostly clear with minor rough UI or loose ends.",
                7: "Fair design, readable cues, and consistent world.",
                8: "Clever puzzles and clean, intuitive systems.",
                9: "Very smart design where everything connected cleanly.",
                10: "Rock-solid logic, fairness, and clarity throughout.",
            ]
        ),
        RatingCriterion(
            id: "e",
            code: "E",
            name: "Enjoyment",
            sfSymbol: "heart.fill",
            shortPrompt: "Plain and simple: how glad are you that you played it?",
            plainExplanation: "Your pure gut check with zero obligation to match review scores. Cozy comfort games and chaotic favorites both belong high here.",
            notToOverthink: "Trust your honest first feeling right now.",
            reflectionQuestions: [
                "Did it fit your mood and energy?",
                "Are you glad you spent your hours here?",
                "Would you recommend it to a friend with similar taste?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Glad to stop", subtitle: "Just wasn't for me"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Fun enough", subtitle: "Nice time while it lasted"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Loved playing", subtitle: "Instant highlight for me"),
            ],
            scoreAnchors: [
                1: "Really disliked it. Wish I had stopped early.",
                2: "Rarely had fun despite giving it a fair shot.",
                3: "Mostly tedious or frustrating with brief sparks.",
                4: "Okay to try, would not replay or return.",
                5: "Neutral and pleasant enough. Easy to move on.",
                6: "Solid fun. Happy to have experienced it once.",
                7: "Good time that kept me smiling most sessions.",
                8: "Loved my hours with this game.",
                9: "Standout favorite of my gaming year.",
                10: "Total joy. Instant all-time favorite game.",
            ]
        ),
    ]

    // MARK: - Replay CAWPILE Criteria (Games)

    private static let replayCriteria: [RatingCriterion] = [
        RatingCriterion(
            id: "c",
            code: "C",
            name: "Controls",
            sfSymbol: "gamecontroller.fill",
            shortPrompt: "Were the controls crisp, responsive, and comfortable?",
            plainExplanation: "For replayable games, feel in your hands matters every single run. Controls, camera, menu speed, and remapping options all count here.",
            notToOverthink: "Accessibility toggles and fast restart buttons deserve big credit.",
            reflectionQuestions: [
                "Did actions fire immediately without fighting the camera?",
                "Were menus fast between runs or matches?",
                "Did it stay comfortable across longer sessions?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Stiff or clunky", subtitle: "Controls got in the way"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Feels solid", subtitle: "Worked well with quirks"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Snappy and crisp", subtitle: "Effortless in my hands"),
            ],
            scoreAnchors: storyCriteria[3].scoreAnchors
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Atmosphere",
            sfSymbol: "sparkles",
            shortPrompt: "Were visuals, audio cues, and style crisp across runs?",
            plainExplanation: "Think readability under pressure, punchy sound cues for hits or rewards, and music that still feels good after dozens of sessions.",
            notToOverthink: "Clean visual clarity beats flashy clutter every time.",
            reflectionQuestions: [
                "Could you read chaotic moments at a glance?",
                "Did audio cues make actions feel punchier?",
                "Did the soundtrack stay pleasant over repeated runs?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Cluttered or harsh", subtitle: "Hard to read or muted audio"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clean and fitting", subtitle: "Easy to read and listen to"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Crisp and energized", subtitle: "Looked and sounded awesome"),
            ],
            scoreAnchors: storyCriteria[1].scoreAnchors
        ),
        RatingCriterion(
            id: "w",
            code: "W",
            name: "World & Variety",
            sfSymbol: "square.grid.2x2.fill",
            shortPrompt: "Did maps, builds, or modes keep runs fresh?",
            plainExplanation: "Covers variety across loadouts, characters, biomes, modifiers, or secrets that reward trying something new.",
            notToOverthink: "Tight, distinct options beat hundreds of tiny stat tweaks.",
            reflectionQuestions: [
                "Did different builds or modes feel genuinely distinct?",
                "Were there fun secrets or goals worth chasing?",
                "Did areas stay interesting after repeat visits?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Samey fast", subtitle: "Very few real options"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Good mix", subtitle: "Decent ways to shake it up"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Tons of variety", subtitle: "Always fresh angles to try"),
            ],
            scoreAnchors: [
                1: "Every run played and looked identically.",
                2: "Very few choices and almost no surprise.",
                3: "One dominant strategy flattened everything else.",
                4: "Variety existed mostly as minor cosmetic tweaks.",
                5: "Enough content for a solid handful of runs.",
                6: "Fun build tweaks kept runs interesting.",
                7: "Good spread of strategies, modes, or maps.",
                8: "Deep, playful systems that reward experimenting.",
                9: "Dozens of hours in and still discovering synergies.",
                10: "Astonishing variety without feeling bloated.",
            ]
        ),
        RatingCriterion(
            id: "p",
            code: "P",
            name: "Pacing & Loop",
            sfSymbol: "arrow.triangle.2.circlepath",
            shortPrompt: "Did the core run loop flow cleanly?",
            plainExplanation: "Measures session length, restart speed, difficulty curve, and how good it feels to jump in for 20 minutes or two hours.",
            notToOverthink: "Easy drop-in, drop-out pacing is a huge win.",
            reflectionQuestions: [
                "Could you fit a satisfying session into a short break?",
                "Did restarting after a loss feel fast and fair?",
                "Did runs escalate smoothly without dull early waits?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Dragged or fussy", subtitle: "Slow starts or tedious downtime"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Good rhythm", subtitle: "Fun across several evenings"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Seamless loop", subtitle: "Zero friction, pure momentum"),
            ],
            scoreAnchors: [
                1: "Felt stale and slow almost immediately.",
                2: "Too much waiting or tedious prep between runs.",
                3: "Early stretches dragged every single time.",
                4: "Fun peaks buried behind uneven pacing.",
                5: "Solid loop for a weekend or two.",
                6: "Easy enough to hop into for a quick session.",
                7: "Satisfying rhythm that kept sessions moving.",
                8: "Great session length and zero annoying friction.",
                9: "Played way past bedtime more than once.",
                10: "Timeless loop I can revisit for years.",
            ]
        ),
        RatingCriterion(
            id: "i",
            code: "I",
            name: "Intrigue",
            sfSymbol: "flame",
            shortPrompt: "Did it give you that 'one more run' pull?",
            plainExplanation: "How strongly the game pulled you back for another attempt, another unlock, or another evening with friends.",
            notToOverthink: "Even short bursts of pure excitement count.",
            reflectionQuestions: [
                "Did losing immediately make you want to hit Retry?",
                "Did unlocks or goals feel motivating without FOMO?",
                "Did you look forward to returning next week?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Wore thin fast", subtitle: "Stopped after a few runs"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Nice pull", subtitle: "Happy to return occasionally"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Super hooky", subtitle: "Endless 'one more run' pull"),
            ],
            scoreAnchors: storyCriteria[4].scoreAnchors
        ),
        RatingCriterion(
            id: "l",
            code: "L",
            name: "Logic & Balance",
            sfSymbol: "puzzlepiece",
            shortPrompt: "Did balance, synergies, and rules feel fair?",
            plainExplanation: "Covers whether wins felt earned, losses felt understandable, and game math stayed fun instead of punishing or random.",
            notToOverthink: "Wild, silly synergies are great as long as losses feel fair.",
            reflectionQuestions: [
                "Could you tell why you lost when a run ended?",
                "Did multiple playstyles feel genuinely viable?",
                "Did randomness create fun stories instead of cheap losses?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Unfair or messy", subtitle: "Cheap losses or broken meta"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly fair", subtitle: "Minor balance quirks"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Tightly balanced", subtitle: "Fair, clever, readable rules"),
            ],
            scoreAnchors: storyCriteria[5].scoreAnchors
        ),
        storyCriteria[6], // Enjoyment
    ]
}
