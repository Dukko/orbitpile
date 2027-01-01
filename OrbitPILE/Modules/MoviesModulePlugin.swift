import Foundation

struct MoviesModulePlugin: RatingModulePlugin {
    static let moduleID = "movies"

    let id = MoviesModulePlugin.moduleID
    let displayName = "Movies"
    let shortName = "Movies"
    let systemName = "CAWPILE"
    let sfSymbol = "film"
    let tagline = "Rate movies step by step using the 7-track CAWPILE method."
    let itemNounSingular = "movie"
    let itemNounPlural = "movies"
    let creatorLabel = "Director"
    let enabledByDefault = false
    let supportsManualAdd = true
    let plannedServiceNames = ["Refract", "Letterboxd", "Trakt", "Jellyfin"]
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
        let ratedScores: [String: Int] = ["c": 8, "a": 9, "w": 8, "p": 9, "i": 9, "l": 8, "e": 9]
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
            scores: ["c": 9, "a": 8, "w": 9],
            currentCriterionID: "p",
            updatedAt: Date()
        )
    }

    // MARK: - Narrative CAWPILE Criteria (Movies)

    private static let narrativeCriteria: [RatingCriterion] = [
        RatingCriterion(
            id: "c",
            code: "C",
            name: "Characters",
            sfSymbol: "person.2.fill",
            shortPrompt: "Did the cast feel real and worth watching?",
            plainExplanation: "Think about performances, chemistry, and how clearly each character came across on screen. A quiet, understated performance counts just as much as a big dramatic one.",
            notToOverthink: "A villain you love to hate still counts as strong character work.",
            reflectionQuestions: [
                "Did the main cast feel like real people rather than movie types?",
                "Did any scene land purely because of a look or line delivery?",
                "Did their choices make sense for who they were?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Stiff or thin", subtitle: "Hard to believe or connect with"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Solid cast", subtitle: "Mostly worked with weak spots"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Standout acting", subtitle: "Memorable, lived-in people"),
            ],
            scoreAnchors: [
                1: "Performances felt flat or pulled me out of every scene.",
                2: "Characters felt like plot props with very little personality.",
                3: "Awkward delivery or chemistry that never clicked.",
                4: "A couple of decent beats, mostly unconvincing.",
                5: "Passable cast. Nobody ruined a scene, nobody amazed me.",
                6: "One or two strong performances carried thinner roles.",
                7: "Believable cast I was happy to follow.",
                8: "Distinct, memorable characters with strong chemistry.",
                9: "Rich performances that made simple scenes hit hard.",
                10: "Favorite cast in a long time. Every scene felt alive.",
            ]
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Atmosphere",
            sfSymbol: "sparkles",
            shortPrompt: "Did the look, sound, and mood pull you in?",
            plainExplanation: "Atmosphere covers cinematography, production design, lighting, score, and sound. Together, did they build a clear world and mood you could step into?",
            notToOverthink: "A single-room drama can score a 10 here if the mood and sound feel deliberate.",
            reflectionQuestions: [
                "When you picture the film, does a specific shot, color, or sound come to mind?",
                "Did the tone stay steady across the whole runtime?",
                "Did it make you forget about the room you were watching in?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Flat backdrop", subtitle: "Never really pulled me in"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clear enough", subtitle: "Nice vibe in stretches"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Very immersive", subtitle: "Felt like being inside it"),
            ],
            scoreAnchors: [
                1: "Blank backdrop. Looked and sounded rushed or lifeless.",
                2: "Very little mood, flat lighting, or distracting audio.",
                3: "Generic look and score that blended into noise.",
                4: "A few atmospheric shots surrounded by flat scenes.",
                5: "Clear enough setting and audio without much lasting feel.",
                6: "Good mood and a couple of great music cues or shots.",
                7: "Strong sense of place, cohesive framing, and clean sound.",
                8: "Rich world with memorable cinematography and music.",
                9: "The mood and score stayed with me after the credits rolled.",
                10: "Completely immersive. Unforgettable look, sound, and feel.",
            ]
        ),
        RatingCriterion(
            id: "w",
            code: "W",
            name: "Writing",
            sfSymbol: "text.bubble.fill",
            shortPrompt: "Did the dialogue and script work for you?",
            plainExplanation: "This covers the screenplay: dialogue, humor, emotional beats, and subtext. Crisp, funny, poetic, or understated scripts all count when they land.",
            notToOverthink: "A movie with sparse dialogue can still score high if every line earns its spot.",
            reflectionQuestions: [
                "Did dialogue sound natural and right for each character?",
                "Were there lines or jokes that stuck with you afterward?",
                "Did scenes show feelings cleanly instead of over-explaining?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Clunky lines", subtitle: "Stiff dialogue or heavy exposition"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Gets it across", subtitle: "Solid script, nothing flashy"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Sharp script", subtitle: "Loved the lines and rhythm"),
            ],
            scoreAnchors: [
                1: "Awkward, clunky dialogue kept pulling me out.",
                2: "Heavy exposition or repetitive scenes tired me out.",
                3: "Noticeably stiff or predictable lines throughout.",
                4: "Decent moments, though the script stumbled too often.",
                5: "Straightforward script that served the plot fine.",
                6: "Natural enough with a few funny or memorable lines.",
                7: "Clean, engaging writing that gave actors good material.",
                8: "Sharp dialogue with beats I stopped to appreciate.",
                9: "Smart, expressive writing from opening scene to credits.",
                10: "Loved every scene. Every line landed just right.",
            ]
        ),
        RatingCriterion(
            id: "p",
            code: "P",
            name: "Plot",
            sfSymbol: "arrow.triangle.branch",
            shortPrompt: "Did the story flow cleanly and stick the landing?",
            plainExplanation: "Plot is about structure, pacing, editing rhythm, and payoff. Whether it is a fast thriller or a quiet hangout movie, did the runtime feel earned?",
            notToOverthink: "Open or quiet endings count as satisfying when they fit the story.",
            reflectionQuestions: [
                "Did any act drag too long or rush past the good part?",
                "Did the editing keep scenes moving at the right rhythm?",
                "Did the ending feel earned by what came before?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Dragged or messy", subtitle: "Lost the thread or flat ending"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly worked", subtitle: "A slow stretch or quick wrap-up"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Tight and earned", subtitle: "Great pacing and landing"),
            ],
            scoreAnchors: [
                1: "Felt aimless or confusing from start to finish.",
                2: "Major pacing problems or dropped plot threads.",
                3: "Kept checking the clock waiting for it to move.",
                4: "Good premise, tripped over the middle or finale.",
                5: "Standard arc. Predictable or uneven in spots.",
                6: "Decent momentum with one slow stretch or rushed ending.",
                7: "Well paced overall with a satisfying finish.",
                8: "Strong build-up, clean turns, and a solid payoff.",
                9: "Tightly structured with very few wasted scenes.",
                10: "Great pacing start to finish. Every thread paid off.",
            ]
        ),
        RatingCriterion(
            id: "i",
            code: "I",
            name: "Intrigue",
            sfSymbol: "flame",
            shortPrompt: "Did it hold your attention the whole time?",
            plainExplanation: "Intrigue measures pull: curiosity, tension, emotional stakes, or simply not wanting to pause the movie or glance at your phone.",
            notToOverthink: "A gentle film you stayed absorbed in for two hours still scores high.",
            reflectionQuestions: [
                "Did you forget about checking your phone while watching?",
                "Were you curious how scenes would play out next?",
                "Did you stay locked in all the way to the credits?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Hard to focus", subtitle: "Kept drifting or checking time"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Steady interest", subtitle: "Engaged once it got going"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Locked in", subtitle: "Never wanted to pause it"),
            ],
            scoreAnchors: [
                1: "Struggled to keep watching past the first act.",
                2: "Checked my phone constantly just to get through.",
                3: "Drifted often and had to rewind scenes.",
                4: "Mild interest here and there, easy to pause.",
                5: "Fine while playing, low urgency to see what happened next.",
                6: "Picked up nicely in the second half.",
                7: "Held my attention comfortably the whole evening.",
                8: "Strong hook. Completely absorbed through key scenes.",
                9: "Really gripping. Leaned forward from start to finish.",
                10: "Could not look away for a second. Time flew by.",
            ]
        ),
        RatingCriterion(
            id: "l",
            code: "L",
            name: "Logic",
            sfSymbol: "puzzlepiece",
            shortPrompt: "Did the world, choices, and direction make sense?",
            plainExplanation: "Logic means internal consistency: did the movie follow its own rules, handle editing and blocking cleanly, and avoid jarring leaps just to force a twist?",
            notToOverthink: "Small nitpicks you only think of in the parking lot do not need to tank the score.",
            reflectionQuestions: [
                "Did characters make believable choices for what they knew?",
                "Did the world's rules stay consistent throughout?",
                "Did any twist feel unfairly contrived or rushed?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Broke its own rules", subtitle: "Plot holes kept popping up"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly believable", subtitle: "One or two small leaps"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Consistent and tight", subtitle: "Everything clicked cleanly"),
            ],
            scoreAnchors: [
                1: "Nothing held up. Kept contradicting its own setup.",
                2: "Characters acted absurdly just to force the ending.",
                3: "Frequent coincidences and obvious continuity holes.",
                4: "Asked for way more suspension of disbelief than earned.",
                5: "A few wobbly moments, easy enough to shrug off.",
                6: "Minor loose ends or contrived beats, otherwise sound.",
                7: "Consistent world and believable choices most of the way.",
                8: "Clear cause and effect. Setups paid off cleanly.",
                9: "Very tight logic. Even early details lined up.",
                10: "Rock-solid consistency. Every twist felt earned.",
            ]
        ),
        RatingCriterion(
            id: "e",
            code: "E",
            name: "Enjoyment",
            sfSymbol: "heart.fill",
            shortPrompt: "Plain and simple: how much did you enjoy it?",
            plainExplanation: "Your gut check. No defending, no trying to sound like a critic. A goofy comfort movie you loved can score a 9, and a prestigious film that left you cold can score a 4.",
            notToOverthink: "Go with the first feeling you had when the credits started.",
            reflectionQuestions: [
                "Are you glad you spent tonight watching this?",
                "Did it fit the mood you were looking for?",
                "Would you recommend it to the right friend?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Not for me", subtitle: "Glad the credits rolled"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Good watch", subtitle: "Enjoyed it once, fairly happy"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Loved it", subtitle: "Big feelings or pure fun"),
            ],
            scoreAnchors: [
                1: "Really disliked it. Wish I had turned it off.",
                2: "Almost nothing clicked for me personally.",
                3: "Mostly dull or frustrating with rare fun moments.",
                4: "Okay to try once, would not watch again.",
                5: "Neutral and pleasant. Totally fine, nothing more.",
                6: "Solidly enjoyable. Glad I watched it once.",
                7: "Good time. Happy to recommend it to a friend.",
                8: "Loved watching this. Hit the exact right note.",
                9: "Huge favorite. Probably talking about it all month.",
                10: "Loved every minute. Instant all-time favorite.",
            ]
        ),
    ]

    // MARK: - Documentary CAWPILE Criteria (Movies)

    private static let documentaryCriteria: [RatingCriterion] = [
        RatingCriterion(
            id: "c",
            code: "C",
            name: "Credibility",
            sfSymbol: "checkmark.shield.fill",
            shortPrompt: "Was it honest, fair, and well reported?",
            plainExplanation: "Credibility asks whether the filmmakers backed up claims with real evidence, fair interviews, and clear context about what remained uncertain.",
            notToOverthink: "Personal essay docs earn credibility through candor about their own lens.",
            reflectionQuestions: [
                "Did claims feel grounded in footage, records, or firsthand voices?",
                "Were limits or opposing views acknowledged fairly?",
                "Did you trust the filmmakers' framing?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Shaky framing", subtitle: "Felt one-sided or loose"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Mostly fair", subtitle: "Solid reporting with gaps"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Well grounded", subtitle: "Transparent and trustworthy"),
            ],
            scoreAnchors: [
                1: "Felt misleading, sloppy, or heavily manipulated.",
                2: "Strong bias with very little real evidence shown.",
                3: "Vague sourcing left big questions unanswered.",
                4: "Interesting footage, questionable conclusions.",
                5: "Fair overview without digging very deep.",
                6: "Mostly reliable with minor blind spots.",
                7: "Well sourced and fair to its subjects.",
                8: "Thorough reporting that earned my confidence.",
                9: "Careful, nuanced, and honest throughout.",
                10: "Model journalism with real clarity and care.",
            ]
        ),
        RatingCriterion(
            id: "a",
            code: "A",
            name: "Atmosphere",
            sfSymbol: "sparkles",
            shortPrompt: "Did the visuals, archival work, and audio immerse you?",
            plainExplanation: "Atmosphere covers cinematography, archival clips, field recordings, score, and sound clarity working together to place you inside the subject.",
            notToOverthink: "Restrained natural sound often hits harder than dramatic strings.",
            reflectionQuestions: [
                "Did shots, archival finds, or graphics bring the story to life?",
                "Were interviews and narration crisp and easy to hear?",
                "Did the mood fit the subject respectfully?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Dry or messy", subtitle: "Static look or distracting mix"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clean and steady", subtitle: "Easy to watch and hear"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Cinematic craft", subtitle: "Rich visuals and sound"),
            ],
            scoreAnchors: [
                1: "Distracting mix, cluttered visuals, or overblown score.",
                2: "Flat talking heads with rough audio.",
                3: "Generic stock look and forgettable background music.",
                4: "Decent footage weighed down by uneven polish.",
                5: "Clean, readable presentation that stayed out of the way.",
                6: "Strong archival finds and balanced audio.",
                7: "Crisp sound and attractive, thoughtful framing.",
                8: "Memorable visuals and music brought places to life.",
                9: "Restrained, gorgeous filmmaking and crystal-clear mix.",
                10: "Stunning documentary craft on every single frame.",
            ]
        ),
        RatingCriterion(
            id: "w",
            code: "W",
            name: "Writing",
            sfSymbol: "quote.bubble",
            shortPrompt: "Were narration, questions, and storytelling clear?",
            plainExplanation: "Even unscripted films have voice. Did the narration, interview structure, and captions explain complex ideas plainly without talking down to you?",
            notToOverthink: "Simple, direct language usually beats heavy voiceover.",
            reflectionQuestions: [
                "Were complex ideas explained smoothly without jargon?",
                "Did interview choices give each person a real voice?",
                "Did the film feel thoughtfully shaped?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Dense or stiff", subtitle: "Hard work to follow along"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Clear and steady", subtitle: "Easy enough to follow"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Crisp and engaging", subtitle: "Lively, clear storytelling"),
            ],
            scoreAnchors: [
                1: "Clunky narration or buried under heavy jargon.",
                2: "Repetitive, overly dry, or confusingly framed.",
                3: "Stiff tone like watching a dull lecture.",
                4: "Manageable, though it took effort to focus.",
                5: "Straightforward storytelling that got ideas across.",
                6: "Warm and readable with several great interview moments.",
                7: "Engaging voice that made tricky topics approachable.",
                8: "Sharp, witty, or moving storytelling throughout.",
                9: "Explained nuanced ideas with real warmth and clarity.",
                10: "Wonderful storytelling. Clear, lively, and effortless.",
            ]
        ),
        RatingCriterion(
            id: "p",
            code: "P",
            name: "Personal impact",
            sfSymbol: "lightbulb",
            shortPrompt: "Did it change how you think or stick with you?",
            plainExplanation: "Covers whether the film left a mark: fresh understanding, empathy, curiosity, or a fact you want to share with a friend.",
            notToOverthink: "Even one sharp insight counts as real impact.",
            reflectionQuestions: [
                "Did you walk away seeing the topic more clearly?",
                "Did it give you something worth telling a friend?",
                "Will parts of it stay with you months from now?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "No lasting spark", subtitle: "Already fading from memory"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Neat takeaways", subtitle: "A few good points to keep"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Eye-opening", subtitle: "Shifted how I see things"),
            ],
            scoreAnchors: [
                1: "Left no impression. Nothing new landed for me.",
                2: "Barely remembered a takeaway the next day.",
                3: "One minor trivia fact, otherwise unchanged.",
                4: "Interesting in the moment, unlikely to stick.",
                5: "Confirmed things I already thought, framed nicely.",
                6: "Learned several neat details worth sharing.",
                7: "Broadened how I think about the subject.",
                8: "Sparked new curiosity or real lasting insight.",
                9: "Changed a view I held or deepened real empathy.",
                10: "One of those rare films that genuinely stays with you.",
            ]
        ),
        RatingCriterion(
            id: "i",
            code: "I",
            name: "Intrigue",
            sfSymbol: "flame",
            shortPrompt: "Did it hold your curiosity all the way through?",
            plainExplanation: "Documentaries need momentum too. Did the timeline, editing, and reveals keep you eager to see what came next?",
            notToOverthink: "Quiet observational docs score high when you happily stay present.",
            reflectionQuestions: [
                "Did any segment drag or feel padded?",
                "Did you want to pause and look up more afterward?",
                "Was it easy to stay off your phone while watching?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Felt like homework", subtitle: "Kept drifting or pausing"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Moderately curious", subtitle: "Solid interest throughout"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Rabbit-hole energy", subtitle: "Gripping like a thriller"),
            ],
            scoreAnchors: [
                1: "Felt like a chore from opening frame to credits.",
                2: "Struggled to focus for more than ten minutes.",
                3: "Lost momentum quickly after the setup.",
                4: "Padded past a good short film.",
                5: "Pleasant watch without much pull.",
                6: "Solid curiosity across most segments.",
                7: "Kept me engaged and eager to share bits.",
                8: "Pulled me forward almost like a mystery.",
                9: "Paused right after credits to read more about it.",
                10: "Gripping start to finish. Learned a ton effortlessly.",
            ]
        ),
        RatingCriterion(
            id: "l",
            code: "L",
            name: "Logic",
            sfSymbol: "point.3.connected.trianglepath.dotted",
            shortPrompt: "Was the structure clear and well argued?",
            plainExplanation: "Logic asks whether the film's editing and argument held together cleanly, connecting evidence to conclusions fairly.",
            notToOverthink: "Disagreeing with a thesis does not mean a low score if it is argued fairly.",
            reflectionQuestions: [
                "Did the conclusions match the evidence shown?",
                "Was the timeline easy to track from act to act?",
                "Did it avoid sloppy generalizations?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "Fuzzy or leaping", subtitle: "Conclusions outran evidence"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Generally clear", subtitle: "A few oversimplified beats"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Clear reasoning", subtitle: "Easy to follow and fair"),
            ],
            scoreAnchors: [
                1: "Contradictory, scattered, or full of logical leaps.",
                2: "Drew huge conclusions from tiny anecdotes.",
                3: "Hard to see how segments supported the main point.",
                4: "Some sound moments weakened by sloppy jumps.",
                5: "Readable structure with a few oversimplified claims.",
                6: "Mostly logical, even where I wanted tighter proof.",
                7: "Clear flow and well-reasoned takeaways throughout.",
                8: "Fair, sharp structure that built step by step.",
                9: "Clear reasoning that handled complexity well.",
                10: "Crystal-clear, rigorous, and balanced start to finish.",
            ]
        ),
        RatingCriterion(
            id: "e",
            code: "E",
            name: "Enjoyment",
            sfSymbol: "heart.fill",
            shortPrompt: "How much did you enjoy watching it?",
            plainExplanation: "Pure personal feeling with zero obligation to match how important the topic is supposed to be.",
            notToOverthink: "Trust your immediate gut reaction right now.",
            reflectionQuestions: [
                "Are you glad you picked this film tonight?",
                "Would you watch another film by this director?",
                "Did it energize, comfort, or move you?",
            ],
            vibeLabels: [
                VibeBand.low.rawValue: RatingVibeCopy(title: "A slog for me", subtitle: "Relieved it ended"),
                VibeBand.mid.rawValue: RatingVibeCopy(title: "Glad I watched", subtitle: "Worthwhile and pleasant"),
                VibeBand.high.rawValue: RatingVibeCopy(title: "Really loved it", subtitle: "One of my favorites"),
            ],
            scoreAnchors: [
                1: "Strongly disliked it. Glad it is done.",
                2: "Almost never enjoyable despite trying.",
                3: "Mostly tedious with rare bright spots.",
                4: "Fine to try once, would not recommend.",
                5: "Okay overall. Informative enough, mild enjoyment.",
                6: "Pleasant, worthwhile watch I am glad I finished.",
                7: "Really enjoyable. Happy to tell a friend.",
                8: "Loved spending time with this film.",
                9: "Big highlight of my watching year.",
                10: "Loved every minute. Instant favorite documentary.",
            ]
        ),
    ]
}
