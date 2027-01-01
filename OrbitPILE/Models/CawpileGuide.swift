import Foundation

struct CawpileSlotGuide: Sendable {
    let slot: CawpileSlot
    let variant: CawpileVariant
    let name: String
    let shortPrompt: String
    let plainExplanation: String
    let notToOverthink: String
    let reflectionQuestions: [String]
    let vibeLabels: [VibeBand: VibeCopy]
    let scoreAnchors: [Int: String]

    struct VibeCopy: Codable, Hashable, Sendable {
        let title: String
        let subtitle: String
    }

    func anchor(for score: Int) -> String {
        let clamped = min(max(score, 1), 10)
        return scoreAnchors[clamped] ?? ""
    }

    func vibeCopy(for band: VibeBand) -> VibeCopy {
        vibeLabels[band] ?? VibeCopy(title: band.rangeLabel, subtitle: "")
    }
}

enum CawpileGuide {
    static func guide(for slot: CawpileSlot, variant: CawpileVariant) -> CawpileSlotGuide {
        switch variant {
        case .fiction:
            return fictionGuides[slot]!
        case .nonfiction:
            return nonfictionGuides[slot]!
        }
    }

    static func slotName(for slot: CawpileSlot, variant: CawpileVariant) -> String {
        guide(for: slot, variant: variant).name
    }

    // MARK: - Fiction

    private static let fictionGuides: [CawpileSlot: CawpileSlotGuide] = [
        .c: CawpileSlotGuide(
            slot: .c,
            variant: .fiction,
            name: "Characters",
            shortPrompt: "Did the people feel real and distinct?",
            plainExplanation: "Think about whether the cast felt like real people who were flawed, memorable, or interesting to follow. You do not have to like a character personally to give them a high score.",
            notToOverthink: "A villain you love to hate still counts as strong character work.",
            reflectionQuestions: [
                "Could you tell characters apart without checking their names?",
                "Did at least one person stick with you after closing the book?",
                "Did their choices make sense for who they were?",
            ],
            vibeLabels: [
                .low: .init(title: "Flat or forgettable", subtitle: "Felt thin or blended together"),
                .mid: .init(title: "Solid enough", subtitle: "Liked a few, forgot the rest"),
                .high: .init(title: "Memorable and real", subtitle: "Still thinking about them"),
            ],
            scoreAnchors: [
                1: "Nobody stood out. I barely remember a single name.",
                2: "Characters felt like plot props with very little personality.",
                3: "Lots of clichés or voices that blended into one person.",
                4: "One brief spark, but mostly forgettable or frustratingly thin.",
                5: "Okay cast. They did their jobs, nothing more.",
                6: "A couple of characters stood out. The side cast felt lighter.",
                7: "I cared about the main cast and believed their feelings.",
                8: "Distinct voices, real flaws, and believable growth.",
                9: "Layered people who felt real even off the page.",
                10: "Favorite cast in a long time. I miss reading about them already.",
            ]
        ),
        .a: CawpileSlotGuide(
            slot: .a,
            variant: .fiction,
            name: "Atmosphere",
            shortPrompt: "Could you see, hear, and feel the world?",
            plainExplanation: "Atmosphere covers setting, mood, and how easy it was to picture the story. Whether it is a cozy bakery, a creepy forest, or a busy space station, did the book give you a clear vibe to step into?",
            notToOverthink: "Spare or quiet stories can still have strong mood when the tone feels deliberate.",
            reflectionQuestions: [
                "When you picture the book, does a specific place or mood come to mind?",
                "Did the tone stay steady (cozy, eerie, tense, quiet)?",
                "Did it pull you out of your own room while reading?",
            ],
            vibeLabels: [
                .low: .init(title: "Hard to picture", subtitle: "Scenes felt blank or generic"),
                .mid: .init(title: "Clear enough", subtitle: "Some nice scenes, a bit uneven"),
                .high: .init(title: "Very immersive", subtitle: "Felt like being there"),
            ],
            scoreAnchors: [
                1: "Blank backdrop. Scenes felt like they floated in empty space.",
                2: "Very little sensory detail. The setting felt like an afterthought.",
                3: "Generic locations that never came into focus.",
                4: "A few vivid moments, mostly washed out or uneven.",
                5: "You know where they are, even if the mood feels mild.",
                6: "Clear setting with a couple of memorable scenes.",
                7: "Strong sense of place and tone across most chapters.",
                8: "Rich setting that was easy to picture and sink into.",
                9: "The mood stayed with me between reading sessions.",
                10: "Completely immersive. It felt like living inside the book's world.",
            ]
        ),
        .w: CawpileSlotGuide(
            slot: .w,
            variant: .fiction,
            name: "Writing",
            shortPrompt: "Did the prose and flow work for you?",
            plainExplanation: "This is not a literature exam. It is just about how the sentences felt to read. Short and punchy, lyrical, funny, or breezy: whatever style worked for you counts.",
            notToOverthink: "Simple, easy-to-read writing can easily be a 9 or 10 if it works.",
            reflectionQuestions: [
                "Did the pages flow smoothly without re-reading clumsy lines?",
                "Were there sentences you wanted to highlight or smile at?",
                "Did the author's voice feel confident and clear?",
            ],
            vibeLabels: [
                .low: .init(title: "Clunky or distracting", subtitle: "Kept tripping over sentences"),
                .mid: .init(title: "Easy and functional", subtitle: "Got the story across fine"),
                .high: .init(title: "A joy to read", subtitle: "Loved the voice and rhythm"),
            ],
            scoreAnchors: [
                1: "Constant stumbling. The writing actively got in the way.",
                2: "Lots of repetition, awkward phrasing, or tiring to follow.",
                3: "Noticeably rough or stiff throughout.",
                4: "Readable in spots, but pulled me out too often.",
                5: "Plain and fine. Nothing distracting, nothing special.",
                6: "Smooth enough with a few standout lines or funny moments.",
                7: "Clean, engaging voice that kept scenes moving well.",
                8: "Sharp writing with lines I stopped to appreciate.",
                9: "Great rhythm and personality in almost every chapter.",
                10: "Highlighted half the book. The style clicked completely.",
            ]
        ),
        .p: CawpileSlotGuide(
            slot: .p,
            variant: .fiction,
            name: "Plot",
            shortPrompt: "Did the story hold together and move?",
            plainExplanation: "Plot is about pacing, structure, and payoff. Whether it is a fast thriller or a quiet slice-of-life story, did events build naturally and end in a satisfying way?",
            notToOverthink: "Low-stakes, cozy books do not need big action. Small arcs still count.",
            reflectionQuestions: [
                "Did any stretch drag too long or rush past the good part?",
                "Did the ending feel earned by what came before?",
                "Looking back, does the story feel cohesive?",
            ],
            vibeLabels: [
                .low: .init(title: "Aimless or messy", subtitle: "Lost the thread or flat ending"),
                .mid: .init(title: "Mostly worked", subtitle: "A slow middle or quick ending"),
                .high: .init(title: "Tight and satisfying", subtitle: "Good pacing and landing"),
            ],
            scoreAnchors: [
                1: "Felt aimless or hard to follow from start to finish.",
                2: "Major pacing problems or dropped plot threads.",
                3: "Long stretches where little seemed to matter or connect.",
                4: "Good premise, but tripped over the middle or ending.",
                5: "Okay arc. Predictable or a bit uneven in spots.",
                6: "Decent momentum with one slow patch or rushed finish.",
                7: "Well paced overall with a satisfying ending.",
                8: "Good build-up, strong turns, and a clean payoff.",
                9: "Tightly structured with very few wasted scenes.",
                10: "Great pacing from start to finish. Every thread paid off.",
            ]
        ),
        .i: CawpileSlotGuide(
            slot: .i,
            variant: .fiction,
            name: "Intrigue",
            shortPrompt: "Did you actually want to keep reading?",
            plainExplanation: "Intrigue is how much the book pulled you back in: curiosity, mystery, emotional tension, or just wanting one more chapter before bed.",
            notToOverthink: "A quiet book you felt curious about every evening still scores high.",
            reflectionQuestions: [
                "Did you wonder what would happen next when you put it down?",
                "Did you catch yourself reading just one more chapter?",
                "How easy was it to pick the book back up after a break?",
            ],
            vibeLabels: [
                .low: .init(title: "Hard to pick up", subtitle: "Kept drifting or checking progress"),
                .mid: .init(title: "Steady interest", subtitle: "Fine once I started reading"),
                .high: .init(title: "Hard to put down", subtitle: "Kept sneaking extra chapters"),
            ],
            scoreAnchors: [
                1: "Felt like a chore every time I opened it.",
                2: "Skimmed just to finish. Very little curiosity left.",
                3: "Had to remind myself why I was turning the next page.",
                4: "Mild interest here and there, easy to put down.",
                5: "Pleasant while reading, not much pull to come back.",
                6: "Picked up nicely in the second half.",
                7: "Looked forward to reading it most days.",
                8: "Strong hook. Regularly read past my stopping point.",
                9: "Really gripping. Thought about it between sessions.",
                10: "Stayed up way too late because I could not stop reading.",
            ]
        ),
        .l: CawpileSlotGuide(
            slot: .l,
            variant: .fiction,
            name: "Logic",
            shortPrompt: "Did the world and its people make sense?",
            plainExplanation: "Logic does not mean realistic. Magic, sci-fi, and weird premises are welcome. It just means internal consistency: did the book play by its own rules and avoid jarring plot holes?",
            notToOverthink: "Small nitpicks you only notice later do not need to tank the score.",
            reflectionQuestions: [
                "Did any twist rely on someone suddenly acting foolish?",
                "Did the world's rules (magic, tech, mystery clues) stay consistent?",
                "When you finished, did anything feel unfairly contrived?",
            ],
            vibeLabels: [
                .low: .init(title: "Broke its own rules", subtitle: "Plot holes kept popping up"),
                .mid: .init(title: "Mostly believable", subtitle: "One or two small leaps"),
                .high: .init(title: "Consistent and tight", subtitle: "Everything clicked cleanly"),
            ],
            scoreAnchors: [
                1: "Nothing held up. It kept contradicting its own setup.",
                2: "Characters acted absurdly just to force the ending.",
                3: "Frequent convenient coincidences and obvious holes.",
                4: "Asked for way more suspension of disbelief than it earned.",
                5: "A few wobbly moments, easy enough to shrug off.",
                6: "Minor loose ends or contrived beats, otherwise sound.",
                7: "Consistent world and believable choices most of the way.",
                8: "Clear cause and effect. Setups paid off cleanly.",
                9: "Very tight logic. Even details from chapter one lined up.",
                10: "Rock-solid consistency. Every twist felt earned.",
            ]
        ),
        .e: CawpileSlotGuide(
            slot: .e,
            variant: .fiction,
            name: "Enjoyment",
            shortPrompt: "Plain and simple: how much did you enjoy it?",
            plainExplanation: "This is your gut check. No defending, no trying to be objective. A messy book you had a blast with can score a 9, and an impressive book that left you cold can score a 4.",
            notToOverthink: "Go with the first feeling that comes up when you close the book.",
            reflectionQuestions: [
                "Are you glad you spent your time reading this?",
                "If a friend asked whether it was worth it, what comes to mind first?",
                "Did it fit what you were in the mood for?",
            ],
            vibeLabels: [
                .low: .init(title: "Glad it's over", subtitle: "Just wasn't for me"),
                .mid: .init(title: "A good time", subtitle: "Enjoyed it without obsession"),
                .high: .init(title: "Loved it", subtitle: "Easy highlight or big feelings"),
            ],
            scoreAnchors: [
                1: "Really disliked it. Wish I had stopped early.",
                2: "Almost nothing clicked for me personally.",
                3: "Mostly dull or frustrating with rare fun moments.",
                4: "Okay to try, would not pick it up again.",
                5: "Neutral and pleasant. Totally fine, nothing more.",
                6: "Solidly enjoyable. Glad I read it once.",
                7: "Good time. I would recommend it to the right friend.",
                8: "Loved reading this. It hit the right note.",
                9: "Huge favorite. I will probably recommend it all month.",
                10: "Loved every page. Instant all-time favorite.",
            ]
        ),
    ]

    // MARK: - Non-Fiction

    private static let nonfictionGuides: [CawpileSlot: CawpileSlotGuide] = [
        .c: CawpileSlotGuide(
            slot: .c,
            variant: .nonfiction,
            name: "Credibility",
            shortPrompt: "Was it well researched and sourced?",
            plainExplanation: "Credibility asks whether the author backed up their claims honestly using sources, lived experience, citations, or clear notes about what is still uncertain.",
            notToOverthink: "Memoirs earn credibility through honesty and self-awareness, not footnotes.",
            reflectionQuestions: [
                "Did claims feel grounded instead of exaggerated?",
                "Were sources, studies, or limits acknowledged clearly?",
                "Did you trust the author as a fair guide to the topic?",
            ],
            vibeLabels: [
                .low: .init(title: "Shaky claims", subtitle: "Felt anecdotal or overstated"),
                .mid: .init(title: "Reasonably solid", subtitle: "Mostly trustworthy with gaps"),
                .high: .init(title: "Well grounded", subtitle: "Transparent and well sourced"),
            ],
            scoreAnchors: [
                1: "Claims felt misleading, sloppy, or unsupported.",
                2: "Heavy cherry-picking with very little real evidence.",
                3: "Vague sourcing. Mostly opinion dressed up as fact.",
                4: "Some solid facts, too many questionable leaps.",
                5: "Basic research. A few claims felt thin.",
                6: "Trustworthy overall, even if it skipped some nuance.",
                7: "Well researched with clear references and fair framing.",
                8: "Thorough, open sourcing that inspired confidence.",
                9: "Careful and nuanced. Even addressed opposing views.",
                10: "Solid, honest research I would happily cite anywhere.",
            ]
        ),
        .a: CawpileSlotGuide(
            slot: .a,
            variant: .nonfiction,
            name: "Authenticity",
            shortPrompt: "Did it say something of its own?",
            plainExplanation: "Authenticity looks for a genuine human voice and a fresh angle. Did the book feel lived-in and original, or like filler stretched out from a blog post?",
            notToOverthink: "Genuine enthusiasm for a niche topic counts as strong authenticity.",
            reflectionQuestions: [
                "Does it feel like only this author could have written this book?",
                "Did it go deeper than surface summaries you have heard before?",
                "Did the voice feel honest instead of overly rehearsed?",
            ],
            vibeLabels: [
                .low: .init(title: "Generic filler", subtitle: "Felt recycled or padded"),
                .mid: .init(title: "Familiar but honest", subtitle: "Solid take with a few fresh bits"),
                .high: .init(title: "Distinct voice", subtitle: "Fresh, candid, unmistakably real"),
            ],
            scoreAnchors: [
                1: "Felt canned or padded just to hit a page count.",
                2: "Mostly tired clichés I could guess from the cover.",
                3: "Very surface-level. Read like stitched-together articles.",
                4: "Earnest, yet lacked its own angle or depth.",
                5: "Honest overview, even if it covered familiar ground.",
                6: "Several fresh stories or angles kept it feeling real.",
                7: "Genuine perspective and real care for the subject.",
                8: "Distinctive voice with memorable firsthand insight.",
                9: "Candid, original, and engaging from start to finish.",
                10: "A genuinely original perspective I have not read anywhere else.",
            ]
        ),
        .w: CawpileSlotGuide(
            slot: .w,
            variant: .nonfiction,
            name: "Writing",
            shortPrompt: "Did the prose and flow work for you?",
            plainExplanation: "Good non-fiction writing makes ideas clear without talking down to you. Did the sentences feel crisp, vivid, funny, or easy to follow?",
            notToOverthink: "Clear, plain language often beats dense academic prose.",
            reflectionQuestions: [
                "Were complex ideas explained smoothly without jargon overload?",
                "Did the chapters feel cleanly organized and paced?",
                "Did you enjoy the author's tone?",
            ],
            vibeLabels: [
                .low: .init(title: "Dry or dense", subtitle: "Hard work just to follow along"),
                .mid: .init(title: "Clear and steady", subtitle: "Easy enough to read"),
                .high: .init(title: "Crisp and engaging", subtitle: "Lively, readable storytelling"),
            ],
            scoreAnchors: [
                1: "Clunky or buried under heavy jargon.",
                2: "Repetitive, overly dry, or confusingly organized.",
                3: "Noticeably stiff, like reading a dull textbook.",
                4: "Manageable, though it took extra effort to focus.",
                5: "Straightforward writing that gets the idea across.",
                6: "Readable and warm with a few great phrases.",
                7: "Engaging style that made tricky ideas approachable.",
                8: "Sharp, witty, or moving prose I enjoyed reading.",
                9: "Told complicated ideas with real clarity and warmth.",
                10: "Wonderful writing. Clear, lively, and easy to sink into.",
            ]
        ),
        .p: CawpileSlotGuide(
            slot: .p,
            variant: .nonfiction,
            name: "Personal impact",
            shortPrompt: "Did it change how you think or act?",
            plainExplanation: "This covers whether the book left a mark: new curiosity, a practical change, validation, or just a cooler way of looking at something.",
            notToOverthink: "Even one fun fact you want to tell friends still counts as impact.",
            reflectionQuestions: [
                "Did you learn something that shifted your perspective?",
                "Did it give you a useful idea, tool, or vocabulary?",
                "Will you still reference parts of it months from now?",
            ],
            vibeLabels: [
                .low: .init(title: "No lasting spark", subtitle: "Already fading from memory"),
                .mid: .init(title: "Neat takeaways", subtitle: "A few good points to keep"),
                .high: .init(title: "Stuck with me", subtitle: "Shifted how I see things"),
            ],
            scoreAnchors: [
                1: "Left no impression. Nothing new landed for me.",
                2: "Barely remembered a takeaway the next day.",
                3: "One minor trivia fact, otherwise unchanged.",
                4: "Interesting in the moment, unlikely to stick.",
                5: "Confirmed things I already thought, phrased nicely.",
                6: "Learned several neat details worth sharing.",
                7: "Broadened how I think about the topic.",
                8: "Sparked new habits, real curiosity, or lasting insight.",
                9: "Changed a view I held or gave me language I will keep using.",
                10: "One of those rare books that genuinely stays with you.",
            ]
        ),
        .i: CawpileSlotGuide(
            slot: .i,
            variant: .nonfiction,
            name: "Intrigue",
            shortPrompt: "Did you want to keep reading?",
            plainExplanation: "Even non-fiction has momentum. Did each chapter make you curious about the next story, puzzle, or idea, or did reading feel like homework?",
            notToOverthink: "It is fine to read in short bursts as long as you were glad to return.",
            reflectionQuestions: [
                "Did you feel curious about what the next chapter would cover?",
                "Did you tell someone mid-read about something you just learned?",
                "Was it easy to jump back into after a pause?",
            ],
            vibeLabels: [
                .low: .init(title: "Felt like homework", subtitle: "Kept stalling between chapters"),
                .mid: .init(title: "Moderately curious", subtitle: "Easy enough in short bursts"),
                .high: .init(title: "Rabbit-hole energy", subtitle: "Kept wanting to learn more"),
            ],
            scoreAnchors: [
                1: "Every chapter felt like assigned reading I wanted to skip.",
                2: "Struggled to focus for more than two pages.",
                3: "Lost momentum quickly after the intro.",
                4: "Dipped in occasionally, mostly skimmed to finish.",
                5: "Pleasant in small doses without much pull.",
                6: "Solid curiosity. Looked forward to several chapters.",
                7: "Kept me engaged and eager to share interesting bits.",
                8: "Pulled me forward almost like a mystery.",
                9: "Kept pausing to look up related topics.",
                10: "Could not put it down. Learned a ton and had fun doing it.",
            ]
        ),
        .l: CawpileSlotGuide(
            slot: .l,
            variant: .nonfiction,
            name: "Logic",
            shortPrompt: "Was it clear and well argued?",
            plainExplanation: "Logic asks whether the author's reasoning holds up: clear structure, fair conclusions, and connections that actually follow from the evidence.",
            notToOverthink: "Disagreeing with a thesis does not mean a low score if it is argued fairly.",
            reflectionQuestions: [
                "Did the conclusions match the evidence shown?",
                "Was the argument easy to trace from chapter to chapter?",
                "Did it avoid sloppy generalizations?",
            ],
            vibeLabels: [
                .low: .init(title: "Fuzzy or leaping", subtitle: "Conclusions outran the evidence"),
                .mid: .init(title: "Generally clear", subtitle: "A few oversimplified stretches"),
                .high: .init(title: "Clear reasoning", subtitle: "Easy to follow and fair"),
            ],
            scoreAnchors: [
                1: "Contradictory, rambling, or full of logical leaps.",
                2: "Drew big conclusions from tiny anecdotes.",
                3: "Hard to see how chapters supported the main point.",
                4: "Some sound points weakened by sloppy reasoning.",
                5: "Readable structure with a few oversimplified claims.",
                6: "Mostly logical, even where I wanted tighter proof.",
                7: "Clear flow and well-reasoned takeaways throughout.",
                8: "Fair, clear structure that built step by step.",
                9: "Sharp reasoning that handled complexity well.",
                10: "Very clear, rigorous, and balanced from page one.",
            ]
        ),
        .e: CawpileSlotGuide(
            slot: .e,
            variant: .nonfiction,
            name: "Enjoyment",
            shortPrompt: "How much did you enjoy reading it?",
            plainExplanation: "Your pure personal enjoyment score. No obligation to match how important the book is supposed to be. Did you have a good time spending hours with it?",
            notToOverthink: "Trust your immediate gut reaction right now.",
            reflectionQuestions: [
                "Are you happy you picked this book over another?",
                "Would you read another book by this author?",
                "Did it energize, comfort, or interest you?",
            ],
            vibeLabels: [
                .low: .init(title: "A slog for me", subtitle: "Relieved to finish it"),
                .mid: .init(title: "Glad I read it", subtitle: "Worthwhile and pleasant"),
                .high: .init(title: "Really loved it", subtitle: "One of my favorites"),
            ],
            scoreAnchors: [
                1: "Strongly disliked it. Glad it is done.",
                2: "Almost never enjoyable despite trying.",
                3: "Mostly tedious with rare bright spots.",
                4: "Fine to skim, would not revisit or recommend.",
                5: "Okay overall. Informative enough, mild enjoyment.",
                6: "Pleasant, worthwhile read I am glad I finished.",
                7: "Really enjoyable. Happy to lend it to a friend.",
                8: "Loved spending time with this book.",
                9: "Big highlight of my reading year.",
                10: "Loved it cover to cover. Instant favorite.",
            ]
        ),
    ]
}
