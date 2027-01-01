import Foundation

struct MoviesModulePlugin: RatingModulePlugin {
    static let moduleID = "movies"

    let id = MoviesModulePlugin.moduleID
    let displayName = "Movies"
    let shortName = "Movies"
    let systemName = "CINEMA"
    let sfSymbol = "film"
    let tagline = "Rate films step by step using the 6-part CINEMA rubric."
    let itemNounSingular = "movie"
    let itemNounPlural = "movies"
    let creatorLabel = "Director"
    let enabledByDefault = false
    let supportsManualAdd = true
    let plannedServiceNames = ["Letterboxd", "Trakt", "Jellyfin"]
    let defaultVariantID = "narrative"

    let variants: [RatingVariantDefinition] = [
        RatingVariantDefinition(
            id: "narrative",
            displayName: "Narrative",
            shortName: "Narrative",
            criteria: Self.narrativeCriteria
        ),
        RatingVariantDefinition(
            id: "documentary",
            displayName: "Documentary",
            shortName: "Docs",
            criteria: Self.documentaryCriteria
        ),
    ]

    func sampleItems() -> [MediaItem] {
        let ratedScores: [String: Int] = ["c": 8, "i": 9, "n": 8, "e": 9, "m": 9, "a": 8]
        let ratedCriteria = Self.narrativeCriteria
        let computedScore = RatingEngine.score(for: ratedScores, criteria: ratedCriteria)
        let computedStars = RatingEngine.stars(for: computedScore)

        return [
            MediaItem(
                id: "movie-harbor-lights",
                moduleID: id,
                title: "Harbor Lights at 3AM",
                subtitle: "Tomasz Kowalski",
                metadataChips: ["2026", "114 min"],
                completedOn: "2026-12-27",
                mediaKindSymbol: "film.fill",
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#E0523E",
                    baseHex: "#1F4E8C",
                    accentHex: "#F4C26B",
                    inkHex: "#F6F1E7",
                    badgeText: "Drama"
                )
            ),
            MediaItem(
                id: "movie-red-desert-express",
                moduleID: id,
                title: "Red Desert Express",
                subtitle: "Sofia Lind",
                metadataChips: ["2026", "128 min"],
                completedOn: "2026-12-21",
                mediaKindSymbol: "film.fill",
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#1F4E8C",
                    baseHex: "#C94C38",
                    accentHex: "#F7E6C4",
                    inkHex: "#FFFDF8",
                    badgeText: "Thriller"
                )
            ),
            MediaItem(
                id: "movie-quiet-glaciers",
                moduleID: id,
                title: "Quiet Glaciers",
                subtitle: "Mei-Ling Chen",
                metadataChips: ["2025", "92 min"],
                completedOn: "2026-12-15",
                mediaKindSymbol: "film.fill",
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#D9961A",
                    baseHex: "#28665A",
                    accentHex: "#E9D9A9",
                    inkHex: "#F7F5EE",
                    badgeText: "Docs"
                )
            ),
            MediaItem(
                id: "movie-copper-satellite",
                moduleID: id,
                title: "Copper Satellite",
                subtitle: "Devon Brooks",
                metadataChips: ["2025", "137 min"],
                completedOn: "2026-11-30",
                mediaKindSymbol: "film.fill",
                existingStars: computedStars,
                rating: ModuleRating(
                    moduleID: id,
                    variantID: "narrative",
                    scores: ratedScores,
                    score: computedScore,
                    stars: computedStars
                ),
                demoCoverStyle: DemoCoverStyle(
                    spineHex: "#E0523E",
                    baseHex: "#2E3557",
                    accentHex: "#F2A68D",
                    inkHex: "#F7F3EB",
                    badgeText: "Sci-fi"
                )
            ),
        ]
    }

    func initialSeedDraft() -> ModuleDraft? {
        ModuleDraft(
            moduleID: id,
            itemID: "movie-harbor-lights",
            itemTitle: "Harbor Lights at 3AM",
            variantID: "narrative",
            scores: ["c": 9, "i": 8],
            currentCriterionID: "n",
            updatedAt: Date()
        )
    }

    // MARK: - Narrative CINEMA Criteria

    private static let narrativeCriteria: [RatingCriterion] = [
        RatingCriterion(
            id: "c",
            code: "C",
            name: "Characters & Acting",
            sfSymbol: "person.2.fill",
            shortPrompt: "Did the cast feel believable and worth watching?",
            plainExplanation: "Think about performances, chemistry, and how clearly each character came across. A quiet, understated performance counts just as much as a big dramatic one.",
            notToOverthink: "You do not have to root for a character personally to appreciate great acting.",
            reflectionQuestions: [
                "Did the main cast feel like real people rather than movie types?",
                "Did any scene land purely because of a look or line delivery?",
                "Did the characters' choices fit who they were?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Stiff or thin", subtitle: "Hard to believe or connect with"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Solid cast", subtitle: "Mostly worked with weak spots"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Standout acting", subtitle: "Memorable, lived-in people"),
            ],
            scoreAnchors: [
                1: "Performances felt flat or pulled me out of every scene.",
                2: "Characters acted like cardboard cutouts reading lines.",
                3: "Awkward delivery or chemistry that never clicked.",
                4: "A couple of decent beats, mostly unconvincing.",
                5: "Passable cast. Nobody ruined a scene, nobody amazed me.",
                6: "One or two strong performances carried thinner roles.",
                7: "Believable cast I was happy to follow.",
                8: "Distinct, memorable characters with strong chemistry.",
                9: "Rich performances that made simple scenes hit hard.",
                10: "Career-best feeling cast. Every single scene felt alive.",
            ]
        ),
        RatingCriterion(
            id: "i",
            code: "I",
            name: "Immersion & World",
            sfSymbol: "sparkles",
            shortPrompt: "Did the movie pull you into its setting and mood?",
            plainExplanation: "This covers atmosphere, production design, and whether the movie felt like a place you could step into for two hours.",
            notToOverthink: "A single-room drama can score a 10 here if the tension and mood are strong.",
            reflectionQuestions: [
                "When you picture the movie, does a clear mood or place pop up first?",
                "Did you forget about checking your phone while watching?",
                "Did locations, costumes, and lighting match the story?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Flat backdrop", subtitle: "Never really pulled me in"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clear setting", subtitle: "Nice vibe in stretches"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Fully absorbed", subtitle: "Felt like being inside it"),
            ],
            scoreAnchors: [
                1: "Completely detached. Felt like watching a bare stage.",
                2: "Looked artificial or rushed with no real mood.",
                3: "Generic look and tone that blended into noise.",
                4: "A few atmospheric moments surrounded by flat scenes.",
                5: "Clear enough setting without much lasting feel.",
                6: "Good mood in key scenes, uneven elsewhere.",
                7: "Cohesive look and atmosphere that kept me engaged.",
                8: "Distinct world that lingered after the credits rolled.",
                9: "Deeply immersive from the opening frame to the end.",
                10: "Felt completely transported for the entire runtime.",
            ]
        ),
        RatingCriterion(
            id: "n",
            code: "N",
            name: "Narrative & Pacing",
            sfSymbol: "arrow.triangle.branch",
            shortPrompt: "Did the story flow cleanly and stick the landing?",
            plainExplanation: "Narrative covers plot structure, momentum, and whether the runtime felt earned. Slow movies can score high if the rhythm feels intentional.",
            notToOverthink: "Open endings count as satisfying when they fit the story.",
            reflectionQuestions: [
                "Did any act drag on too long or feel rushed?",
                "Did setups earlier in the film pay off cleanly?",
                "Was the ending earned by what came before?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Dragged or messy", subtitle: "Lost momentum or weak ending"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly worked", subtitle: "A slow patch or bumpy turn"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Tight and earned", subtitle: "Great rhythm and payoff"),
            ],
            scoreAnchors: [
                1: "Confusing, aimless, or broken from start to finish.",
                2: "Major plot holes or stretches where nothing happened.",
                3: "Keep checking the clock waiting for it to move.",
                4: "Fun idea, but the middle or finale stumbled.",
                5: "Standard story beats that got the job done.",
                6: "Solid momentum with one saggy act or rushed wrap-up.",
                7: "Well paced overall with a satisfying finish.",
                8: "Sharp structure with clean turns and strong payoff.",
                9: "Almost zero wasted runtime. Every scene mattered.",
                10: "Taut, cohesive storytelling from the first minute to the last.",
            ]
        ),
        RatingCriterion(
            id: "e",
            code: "E",
            name: "Emotion & Enjoyment",
            sfSymbol: "heart.fill",
            shortPrompt: "Plain gut check: how much did you enjoy watching it?",
            plainExplanation: "This is where personal taste lives without apology. Fun popcorn movies, comfort rewatches, and films that genuinely moved you all score high here.",
            notToOverthink: "Go with the first feeling you had when the credits started.",
            reflectionQuestions: [
                "Are you glad you spent tonight watching this?",
                "Did it make you laugh, tense up, tear up, or smile?",
                "Would you recommend it to the right friend?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Not for me", subtitle: "Glad the credits rolled"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Good watch", subtitle: "Enjoyed it once, fairly happy"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Loved it", subtitle: "Big feelings or pure fun"),
            ],
            scoreAnchors: [
                1: "Really disliked watching it. Nearly turned it off.",
                2: "Almost nothing landed for me personally.",
                3: "Mostly boring or annoying with rare bright spots.",
                4: "Fine background watch, would not revisit.",
                5: "Neutral and pleasant enough. Totally fine.",
                6: "Solidly fun or moving. Glad I saw it once.",
                7: "Really good time. Happy to recommend it.",
                8: "Hit the exact mood I wanted and stuck with me.",
                9: "One of my favorite watches this year.",
                10: "Pure magic. Instant all-time favorite movie.",
            ]
        ),
        RatingCriterion(
            id: "m",
            code: "M",
            name: "Music & Sound",
            sfSymbol: "waveform",
            shortPrompt: "Did the score, songs, and sound lift the movie?",
            plainExplanation: "Movie audio is more than just the soundtrack. It covers sound effects, crisp dialogue, silence used well, and musical cues.",
            notToOverthink: "If you could hear every line clearly and the quiet felt tense, that counts.",
            reflectionQuestions: [
                "Did any musical cue or song stick in your head afterward?",
                "Was dialogue clear without constantly adjusting volume?",
                "Did sound effects or silence build real tension or warmth?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Muddled or flat", subtitle: "Audio distracted or felt empty"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clean and fitting", subtitle: "Did its job well enough"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Standout sound", subtitle: "Elevated every big moment"),
            ],
            scoreAnchors: [
                1: "Harsh mix, buried dialogue, or distracting music.",
                2: "Audio felt cheap or clashed badly with scenes.",
                3: "Forgettable sound and clunky needle drops.",
                4: "A bit muddy or overly loud in spots.",
                5: "Clean enough audio that never got in the way.",
                6: "A couple of great music cues or crisp effects.",
                7: "Thoughtful score and balanced sound design.",
                8: "Music and audio noticeably heightened key scenes.",
                9: "Memorable score I already want to listen to again.",
                10: "Iconic soundscape and music from start to finish.",
            ]
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Art & Direction",
            sfSymbol: "camera.aperture",
            shortPrompt: "Did the camera work, editing, and style feel intentional?",
            plainExplanation: "Think about framing, color, editing rhythm, and the director's overall touch. Stylish flashy visuals and clean understated craft both count.",
            notToOverthink: "You do not need film-school terms. Just ask if it looked thoughtfully made.",
            reflectionQuestions: [
                "Can you still picture one or two favorite shots?",
                "Did cuts feel smooth and purposeful instead of choppy?",
                "Did the movie feel like it had a confident visual voice?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Clumsy or bland", subtitle: "Choppy cuts or flat framing"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clean craft", subtitle: "Competent and easy to follow"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Striking style", subtitle: "Confident shots and editing"),
            ],
            scoreAnchors: [
                1: "Messy framing or jarring cuts made scenes hard to watch.",
                2: "Very flat visual language with little thought shown.",
                3: "Stiff camera work or repetitive television-style coverage.",
                4: "Competent basics, though visually uninspired.",
                5: "Clean, readable filming that served the script.",
                6: "Nice color or framing with a few sharp transitions.",
                7: "Confident direction and smooth, engaging editing.",
                8: "Distinctive visual eye with memorable shots.",
                9: "Gorgeously composed and tightly edited throughout.",
                10: "Every frame felt crafted. Visually unforgettable.",
            ]
        ),
    ]

    // MARK: - Documentary CINEMA Criteria

    private static let documentaryCriteria: [RatingCriterion] = [
        RatingCriterion(
            id: "c",
            code: "C",
            name: "Credibility",
            sfSymbol: "checkmark.shield.fill",
            shortPrompt: "Did the film feel honest, fair, and well reported?",
            plainExplanation: "Credibility asks whether the documentary gave fair context, showed real evidence, and avoided sensational leaps.",
            notToOverthink: "Personal essay films earn credibility through candor about their own lens.",
            reflectionQuestions: [
                "Did claims feel backed by interviews, footage, or clear sources?",
                "Were limits or opposing perspectives acknowledged fairly?",
                "Did you trust the filmmakers' framing?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Shaky framing", subtitle: "Felt one-sided or loose"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly fair", subtitle: "Solid reporting with gaps"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Well grounded", subtitle: "Transparent and trustworthy"),
            ],
            scoreAnchors: [
                1: "Felt misleading or heavily manipulated.",
                2: "Strong bias with thin evidence shown.",
                3: "Vague sourcing that left big questions open.",
                4: "Interesting footage, questionable conclusions.",
                5: "Fair overview without digging very deep.",
                6: "Mostly reliable with minor blind spots.",
                7: "Well sourced and fair to its subjects.",
                8: "Thorough reporting that earned my trust.",
                9: "Careful, nuanced, and honest throughout.",
                10: "Model journalism with real clarity and care.",
            ]
        ),
        RatingCriterion(
            id: "i",
            code: "I",
            name: "Insight",
            sfSymbol: "lightbulb.fill",
            shortPrompt: "Did you walk away seeing the topic more clearly?",
            plainExplanation: "Insight measures what you gained: fresh facts, human nuance, or a perspective you had not thought about before.",
            notToOverthink: "Deepening empathy for a familiar topic counts just as much as brand-new facts.",
            reflectionQuestions: [
                "Did at least one idea stay in your head afterward?",
                "Did it go past surface summaries you already knew?",
                "Would you tell a friend something you learned from it?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Nothing new", subtitle: "Felt thin or recycled"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "A few takeaways", subtitle: "Worthwhile snapshot"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Eye-opening", subtitle: "Shifted how I see the topic"),
            ],
            scoreAnchors: [
                1: "Left with zero new context or understanding.",
                2: "Stayed totally surface-level the whole time.",
                3: "Read like a quick online summary stretched out.",
                4: "One neat detail, otherwise familiar territory.",
                5: "Solid primer on a topic I vaguely knew.",
                6: "Several memorable facts and human moments.",
                7: "Gave me a much richer picture of the subject.",
                8: "Sharp, unexpected angles that stuck with me.",
                9: "Changed how I think about the whole topic.",
                10: "Unforgettable insight I will reference for years.",
            ]
        ),
        RatingCriterion(
            id: "n",
            code: "N",
            name: "Narrative Flow",
            sfSymbol: "arrow.triangle.branch",
            shortPrompt: "Did it tell a clear, engaging story?",
            plainExplanation: "Even non-fiction needs momentum. Did the documentary organize interviews, timeline, and stakes so it felt easy to follow?",
            notToOverthink: "Quiet observational documentaries can flow great without a big twist.",
            reflectionQuestions: [
                "Was it easy to track who was speaking and why it mattered?",
                "Did any segment drag or feel padded?",
                "Did the ending bring the threads together cleanly?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Hard to follow", subtitle: "Scattered or padded runtime"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clear enough", subtitle: "Solid thread with slow spots"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Gripping arc", subtitle: "Moved like a great story"),
            ],
            scoreAnchors: [
                1: "Scattered clips with no clear thread.",
                2: "Confusing jumps and lots of filler.",
                3: "Felt padded out past a good short film.",
                4: "Good topic, bumpy organization.",
                5: "Straightforward timeline that worked fine.",
                6: "Easy to watch with one slower section.",
                7: "Well shaped story that kept my attention.",
                8: "Strong momentum and thoughtful pacing.",
                9: "Compelling structure with zero wasted minutes.",
                10: "Gripping from the opening scene to the credits.",
            ]
        ),
        RatingCriterion(
            id: "e",
            code: "E",
            name: "Emotion & Impact",
            sfSymbol: "heart.fill",
            shortPrompt: "Did it move you or hold your curiosity?",
            plainExplanation: "Gut check on how strongly the documentary connected with you personally, whether through warmth, wonder, humor, or urgency.",
            notToOverthink: "Trust how you felt right after finishing it.",
            reflectionQuestions: [
                "Did you care deeply about the people or question on screen?",
                "Are you glad you spent time with it?",
                "Did it spark curiosity to look up more afterward?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Felt like homework", subtitle: "Never clicked emotionally"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Glad I watched", subtitle: "Interesting and worthwhile"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Deeply moved", subtitle: "Stayed with me afterward"),
            ],
            scoreAnchors: [
                1: "Felt like a chore from start to finish.",
                2: "Struggled to stay awake or engaged.",
                3: "Mildly informative, very dry.",
                4: "Interesting premise that left me cold.",
                5: "Pleasant watch that held mild interest.",
                6: "Enjoyable and glad I learned about it.",
                7: "Engaging and genuinely affecting in spots.",
                8: "Stayed on my mind long after the film ended.",
                9: "Deeply moving highlight of my year.",
                10: "Powerful, unforgettable documentary experience.",
            ]
        ),
        RatingCriterion(
            id: "m",
            code: "M",
            name: "Music & Audio",
            sfSymbol: "waveform",
            shortPrompt: "Did the sound and score support the story without manipulating it?",
            plainExplanation: "Audio covers narration clarity, interview sound, ambient field recordings, and how respectfully the music fits.",
            notToOverthink: "Subtle natural sound often works better than dramatic strings.",
            reflectionQuestions: [
                "Were interviews and narration crisp and easy to hear?",
                "Did the score support the mood without feeling heavy-handed?",
                "Did natural location sounds add real texture?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Overdone or muddy", subtitle: "Sound got in the way"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clear and steady", subtitle: "Balanced and easy to hear"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Rich soundscape", subtitle: "Thoughtful music and texture"),
            ],
            scoreAnchors: [
                1: "Distracting mix or overly dramatic music throughout.",
                2: "Rough audio made interviews hard to follow.",
                3: "Generic stock music that flattened key moments.",
                4: "Clear enough, though slightly pushy or uneven.",
                5: "Clean standard mix that stayed out of the way.",
                6: "Nice balance with a few resonant audio moments.",
                7: "Thoughtful score and crisp field audio.",
                8: "Audio choices brought the locations to life.",
                9: "Restrained, memorable score and crystal-clear mix.",
                10: "Extraordinary sound design that carried real emotion.",
            ]
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Art & Editing",
            sfSymbol: "camera.aperture",
            shortPrompt: "Did the visuals, archival work, and editing shine?",
            plainExplanation: "Look at how cleanly footage, graphics, archival clips, and cinematography worked together.",
            notToOverthink: "Smart archival assembly can be just as impressive as sweeping aerial shots.",
            reflectionQuestions: [
                "Were graphics, maps, or subtitles clear and helpful?",
                "Did the editing rhythm keep interviews lively?",
                "Did any shots stay vividly in your memory?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Dry or messy", subtitle: "Static talking heads or clutter"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clean presentation", subtitle: "Easy to follow visually"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Cinematic craft", subtitle: "Sharp editing and visuals"),
            ],
            scoreAnchors: [
                1: "Cluttered visuals or confusing cuts.",
                2: "Static and flat with very little visual care.",
                3: "Basic talking-head layout with minimal polish.",
                4: "Decent footage, clunky transitions.",
                5: "Clear, readable visual presentation.",
                6: "Strong archival finds and tidy pacing.",
                7: "Crisp editing and attractive visual framing.",
                8: "Memorable cinematography and smart visual storytelling.",
                9: "Seamless blend of footage, pacing, and art.",
                10: "Stunning documentary filmmaking on every frame.",
            ]
        ),
    ]
}
