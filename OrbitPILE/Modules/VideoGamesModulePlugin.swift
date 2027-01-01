import Foundation

struct VideoGamesModulePlugin: RatingModulePlugin {
    static let moduleID = "games"

    let id = VideoGamesModulePlugin.moduleID
    let displayName = "Video Games"
    let shortName = "Games"
    let systemName = "PLAYED"
    let sfSymbol = "gamecontroller"
    let tagline = "Rate finished or paused games with the 6-part PLAYED rubric."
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
        let ratedScores: [String: Int] = ["p": 9, "l": 9, "a": 8, "y": 8, "e": 9, "d": 8]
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
            scores: ["p": 9, "l": 8],
            currentCriterionID: "a",
            updatedAt: Date()
        )
    }

    // MARK: - Story PLAYED Criteria

    private static let storyCriteria: [RatingCriterion] = [
        RatingCriterion(
            id: "p",
            code: "P",
            name: "Play & Feel",
            sfSymbol: "gamecontroller.fill",
            shortPrompt: "Did the controls and core actions feel good?",
            plainExplanation: "Think about responsiveness, moment-to-moment controls, and how satisfying it felt just to move around, explore, or solve puzzles.",
            notToOverthink: "Simple two-button mechanics can easily score a 10 if they feel crisp.",
            reflectionQuestions: [
                "Did pressing buttons feel responsive and natural?",
                "Was the core mechanic still fun hours into the game?",
                "Did fights, jumps, or menus stay out of your way?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Clunky or stiff", subtitle: "Fought the controls often"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Feels fine", subtitle: "Solid with small quirks"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Crisp and fun", subtitle: "Felt great in my hands"),
            ],
            scoreAnchors: [
                1: "Controls actively frustrated me every session.",
                2: "Floaty, laggy, or awkward to navigate constantly.",
                3: "Core mechanics grew tiresome fast.",
                4: "Workable once learned, still felt stiff.",
                5: "Standard controls that got the job done.",
                6: "Mostly smooth with a few annoying hiccups.",
                7: "Solid, satisfying feel across the whole game.",
                8: "Tight, responsive mechanics I really enjoyed.",
                9: "Incredibly snappy and rewarding to play.",
                10: "Best-in-class feel. Fun just to move around.",
            ]
        ),
        RatingCriterion(
            id: "l",
            code: "L",
            name: "Look & World",
            sfSymbol: "paintpalette.fill",
            shortPrompt: "Did the art style and world draw you in?",
            plainExplanation: "This is about art direction, readability, and atmosphere rather than raw resolution or expensive graphics.",
            notToOverthink: "Stylized pixel art or hand-drawn indie games can easily outshine realism here.",
            reflectionQuestions: [
                "Could you read the screen easily without visual clutter?",
                "Did regions or levels feel distinct and memorable?",
                "Did the visual style match the mood of the game?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Bland or cluttered", subtitle: "Hard to read or forgettable"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Nice looking", subtitle: "Clean style with strong spots"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Stunning world", subtitle: "Easy to get lost inside"),
            ],
            scoreAnchors: [
                1: "Cluttered, muddy, or exhausting to look at.",
                2: "Flat art with very little personality.",
                3: "Repetitive zones that blended together.",
                4: "Cute ideas weighed down by messy readability.",
                5: "Clean, functional visuals that did their job.",
                6: "Attractive world with a couple standout areas.",
                7: "Cohesive art direction and pleasant environments.",
                8: "Memorable, well crafted world I loved exploring.",
                9: "Gorgeous art and atmosphere in almost every room.",
                10: "Unforgettable visual identity. Took tons of screenshots.",
            ]
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Audio & Music",
            sfSymbol: "headphones",
            shortPrompt: "Did the soundtrack and effects click?",
            plainExplanation: "Includes music, sound effects, voice acting, and crisp feedback when you land a hit, pick up an item, or solve a puzzle.",
            notToOverthink: "A cozy lo-fi loop you happily listened to for ten hours scores high.",
            reflectionQuestions: [
                "Are any themes still stuck in your head?",
                "Did sound effects make actions feel punchier?",
                "Did music match quiet and intense moments?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Muted or harsh", subtitle: "Turned down volume quickly"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Pleasant audio", subtitle: "Fitted the game cleanly"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Killer soundtrack", subtitle: "Elevated every session"),
            ],
            scoreAnchors: [
                1: "Irritating loops or jarring effects made me mute it.",
                2: "Audio felt flat or poorly balanced throughout.",
                3: "Forgettable background music and thin effects.",
                4: "A few nice tracks, mostly repetitive.",
                5: "Decent soundtrack that never distracted me.",
                6: "Good vibes and crisp feedback sounds.",
                7: "Strong soundtrack I looked forward to hearing.",
                8: "Memorable themes and punchy sound design.",
                9: "Already saved favorite tracks to my playlist.",
                10: "All-time great game soundtrack and audio design.",
            ]
        ),
        RatingCriterion(
            id: "y",
            code: "Y",
            name: "Your Story",
            sfSymbol: "text.book.closed.fill",
            shortPrompt: "Did the writing, cast, or themes land?",
            plainExplanation: "Covers dialogue, characters, lore, and emotional arc. Even light, funny writing counts when it matches the game.",
            notToOverthink: "A short, heartfelt story matters just as much as a huge epic.",
            reflectionQuestions: [
                "Did you care about the characters or mystery?",
                "Did dialogue feel crisp instead of bloated?",
                "Did the ending feel satisfying?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Skipped text", subtitle: "Flat writing or weak cast"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Solid story", subtitle: "Enough to carry me forward"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Stuck with me", subtitle: "Great writing and ending"),
            ],
            scoreAnchors: [
                1: "Wanted to skip every single cutscene and line.",
                2: "Confusing plot or awkward writing throughout.",
                3: "Very thin excuse to walk to the next objective.",
                4: "Good premise, uneven dialogue or flat finish.",
                5: "Okay story that kept things moving cleanly.",
                6: "Likable cast with several fun or touching scenes.",
                7: "Well written story that added real weight.",
                8: "Memorable characters and sharp, heartfelt writing.",
                9: "Genuinely moving arc that lingered afterward.",
                10: "Favorite story I have played in a long time.",
            ]
        ),
        RatingCriterion(
            id: "e",
            code: "E",
            name: "Enjoyment",
            sfSymbol: "heart.fill",
            shortPrompt: "Gut check: how glad are you that you played it?",
            plainExplanation: "Pure personal feeling with zero obligation to match critic scores. Cozy comfort games and chaotic favorites both belong high here.",
            notToOverthink: "Go with your honest first reaction.",
            reflectionQuestions: [
                "Did you look forward to booting it up after a long day?",
                "Did it respect your mood and energy?",
                "Would you tell a friend with similar taste to play it?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Glad to stop", subtitle: "Felt like work for me"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Fun enough", subtitle: "Nice time while it lasted"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Loved playing", subtitle: "Hard to put the controller down"),
            ],
            scoreAnchors: [
                1: "Really disliked it. Wish I had stopped early.",
                2: "Rarely had fun despite giving it a fair shot.",
                3: "Mostly tedious or frustrating with brief sparks.",
                4: "Fine curiosity try, would not go back.",
                5: "Pleasant enough, easy to move on from.",
                6: "Solid fun. Happy to have experienced it.",
                7: "Good time that kept me smiling most sessions.",
                8: "Really loved my hours with this game.",
                9: "Standout favorite of the year.",
                10: "Total obsession. Instant all-time favorite.",
            ]
        ),
        RatingCriterion(
            id: "d",
            code: "D",
            name: "Design & Pacing",
            sfSymbol: "slider.horizontal.3",
            shortPrompt: "Did it respect your time and flow cleanly?",
            plainExplanation: "Design covers UI clarity, difficulty balance, save points, accessibility options, and whether filler dragged down the good parts.",
            notToOverthink: "Helpful checkpoints and clean menus are worth real credit.",
            reflectionQuestions: [
                "Were goals clear without needing a guide constantly?",
                "Did checkpoints, fast travel, or hints feel fair?",
                "Did the game end before wearing out its welcome?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Padded or fussy", subtitle: "Lots of friction or filler"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly smooth", subtitle: "One or two frustrating spots"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Super thoughtful", subtitle: "Clean flow, respected my time"),
            ],
            scoreAnchors: [
                1: "Confusing menus, unfair spikes, or broken pacing.",
                2: "Heavy grind or filler drowned out the fun.",
                3: "Repeatedly had to look up unclear objectives.",
                4: "Rough quality-of-life edges slowed me down.",
                5: "Mostly fair structure with typical minor flaws.",
                6: "Smooth progression with one slow stretch.",
                7: "Respects my time with clear cues and fair pacing.",
                8: "Smart level design, clean UI, great length.",
                9: "Thoughtful checkpoints and zero wasted hours.",
                10: "Masterfully paced and welcoming from start to finish.",
            ]
        ),
    ]

    // MARK: - Replay PLAYED Criteria

    private static let replayCriteria: [RatingCriterion] = [
        storyCriteria[0], // Play & Feel
        RatingCriterion(
            id: "l",
            code: "L",
            name: "Look & Polish",
            sfSymbol: "sparkles",
            shortPrompt: "Was it readable, snappy, and visually distinct?",
            plainExplanation: "For replayable games, clarity under pressure matters most. Could you read enemies, terrain, and UI at a glance?",
            notToOverthink: "Fast, clean performance counts heavily here.",
            reflectionQuestions: [
                "Could you read chaotic moments clearly?",
                "Did frames, menus, and animations feel polished?",
                "Did the aesthetic keep sessions feeling fresh?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Hard to read", subtitle: "Cluttered or rough polish"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clean enough", subtitle: "Solid look and speed"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Crisp and polished", subtitle: "Super readable at speed"),
            ],
            scoreAnchors: storyCriteria[1].scoreAnchors
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Audio & Feedback",
            sfSymbol: "headphones",
            shortPrompt: "Did audio cues and music keep runs energized?",
            plainExplanation: "Audio feedback covers sound cues for threats, rewards, combos, and music that stays enjoyable after many hours.",
            notToOverthink: "A soundtrack you never got tired of repeating earns high marks.",
            reflectionQuestions: [
                "Did audio cues help you react or feel rewarded?",
                "Did the music stay pleasant across repeated runs?",
                "Did sound effects give actions great punch?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Repetitive or harsh", subtitle: "Turned music off early"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Solid cues", subtitle: "Worked well across runs"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Energizing audio", subtitle: "Made every loop feel great"),
            ],
            scoreAnchors: storyCriteria[2].scoreAnchors
        ),
        RatingCriterion(
            id: "y",
            code: "Y",
            name: "Your Loop",
            sfSymbol: "arrow.triangle.2.circlepath",
            shortPrompt: "Did the 'one more run' loop actually hook you?",
            plainExplanation: "Measures how rewarding the core cycle of play, risk, reward, and restart feels when you jump in for a short or long session.",
            notToOverthink: "Easy drop-in, drop-out fun is a huge plus.",
            reflectionQuestions: [
                "Did losing or finishing make you want to try again?",
                "Did progress feel meaningful between sessions?",
                "Was it easy to play for just 20 minutes?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Wore thin fast", subtitle: "Stopped after a few runs"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Good loop", subtitle: "Fun for several evenings"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Super hooky", subtitle: "Endless 'one more run' pull"),
            ],
            scoreAnchors: [
                1: "Felt stale almost immediately.",
                2: "Too much repetition with very little payoff.",
                3: "Hard to motivate myself to start another run.",
                4: "Fun briefly, lost its spark quickly.",
                5: "Solid loop for a weekend or two.",
                6: "Easy to hop into when I wanted something light.",
                7: "Satisfying rhythm that kept pulling me back.",
                8: "Very hooky loop with great short sessions.",
                9: "Played way past bedtime more than once.",
                10: "Timeless loop I can revisit for years.",
            ]
        ),
        storyCriteria[4], // Enjoyment
        RatingCriterion(
            id: "d",
            code: "D",
            name: "Depth & Variety",
            sfSymbol: "square.grid.2x2.fill",
            shortPrompt: "Did builds, modes, or maps stay fresh over time?",
            plainExplanation: "Depth covers how much interesting variety you get through strategies, loadouts, modifiers, maps, or challenges.",
            notToOverthink: "You do not need hundreds of unlocks if the core options feel genuinely different.",
            reflectionQuestions: [
                "Did different runs or builds feel genuinely distinct?",
                "Were there fun secrets or goals to chase?",
                "Did balance feel fair rather than relying on one trick?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Samey fast", subtitle: "Very few real options"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Good mix", subtitle: "Decent ways to shake it up"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Tons of depth", subtitle: "Always fresh angles to try"),
            ],
            scoreAnchors: [
                1: "Every run played identically.",
                2: "Very few choices and almost no surprise.",
                3: "One dominant strategy flattened everything else.",
                4: "Variety existed mostly as cosmetic tweaks.",
                5: "Enough content for a solid handful of runs.",
                6: "Fun build tweaks kept runs interesting.",
                7: "Good spread of strategies, modes, or maps.",
                8: "Deep, playful systems that reward experimenting.",
                9: "Dozens of hours in and still discovering synergies.",
                10: "Astonishing depth and variety without feeling bloated.",
            ]
        ),
    ]
}
