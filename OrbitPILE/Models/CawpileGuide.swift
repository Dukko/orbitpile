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

    struct VibeCopy: Sendable {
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
            plainExplanation: "This is about whether the cast felt like actual people—flawed, memorable, or interesting to spend time with. You don't have to *like* a character personally to give them a high score.",
            notToOverthink: "A villain you love to hate still counts as great character work.",
            reflectionQuestions: [
                "Could you tell characters apart without checking their names?",
                "Did at least one person stick in your head after closing the book?",
                "Did their choices make emotional sense for who they were?",
            ],
            vibeLabels: [
                .low: .init(title: "Flat or hard to track", subtitle: "Felt like cardboard or blended together"),
                .mid: .init(title: "Solid enough", subtitle: "Liked a few, forgot the rest"),
                .high: .init(title: "Alive and memorable", subtitle: "Still thinking about them"),
            ],
            scoreAnchors: [
                1: "No one felt distinct—I barely remember a single name.",
                2: "Characters felt like plot props with almost no personality.",
                3: "Lots of clichés or voices that blended into one person.",
                4: "One brief spark, but mostly forgettable or frustratingly thin.",
                5: "Serviceable cast—they did their jobs, nothing more.",
                6: "A couple of characters stood out; side cast felt lighter.",
                7: "I cared about the main cast and believed their feelings.",
                8: "Distinct voices, real flaws, and genuine emotional growth.",
                9: "Deeply layered people who felt real even off the page.",
                10: "All-time favorite cast—I miss hanging out with them already.",
            ]
        ),
        .a: CawpileSlotGuide(
            slot: .a,
            variant: .fiction,
            name: "Atmosphere",
            shortPrompt: "Could you see, hear, and feel the world?",
            plainExplanation: "Atmosphere covers setting, mood, and immersion. Whether it's a cozy bakery, a creepy forest, or a bustling space station, did the book create a distinct vibe you could step into?",
            notToOverthink: "Minimalist stories can still have strong mood if the tone feels deliberate.",
            reflectionQuestions: [
                "When you picture the book, does a specific place or lighting pop up?",
                "Did the mood stay consistent—cozy, eerie, tense, dreamy?",
                "Did it pull you out of your own room while reading?",
            ],
            vibeLabels: [
                .low: .init(title: "White room", subtitle: "Hard to picture where anything happened"),
                .mid: .init(title: "Clear enough", subtitle: "Some nice scenes, a bit uneven"),
                .high: .init(title: "Totally immersive", subtitle: "Felt like visiting a real place"),
            ],
            scoreAnchors: [
                1: "Completely blank backdrop—scenes floated in empty space.",
                2: "Very little sensory detail; setting felt like an afterthought.",
                3: "Generic locations that never came into focus.",
                4: "A few visual moments, mostly washed out or inconsistent.",
                5: "You know where they are, even if the mood feels mild.",
                6: "Clear setting with a couple of memorable scenes.",
                7: "Strong sense of place and tone throughout most chapters.",
                8: "Vivid sensory world—easy to picture, hear, and sink into.",
                9: "The mood wrapped around me even between reading sessions.",
                10: "Pure transport—I lived inside this book's atmosphere.",
            ]
        ),
        .w: CawpileSlotGuide(
            slot: .w,
            variant: .fiction,
            name: "Writing",
            shortPrompt: "Did the prose and flow work for you?",
            plainExplanation: "This isn't a literature exam—it's about how the sentences felt in *your* brain. Crisp and punchy, lyrical and poetic, funny and breezy—whichever style clicked for you counts.",
            notToOverthink: "Simple, accessible writing can easily be a 9 or 10 if it sings.",
            reflectionQuestions: [
                "Did your eyes glide smoothly without re-reading clumsy lines?",
                "Were there sentences you wanted to highlight or smile at?",
                "Did the author's voice feel confident and intentional?",
            ],
            vibeLabels: [
                .low: .init(title: "Clunky or distracting", subtitle: "Kept tripping over sentences"),
                .mid: .init(title: "Easy and functional", subtitle: "Got the story across fine"),
                .high: .init(title: "A joy to read", subtitle: "Loved the voice and rhythm"),
            ],
            scoreAnchors: [
                1: "Constant stumbling—the prose actively got in the way.",
                2: "Heavy repetition, awkward phrasing, or exhausting to parse.",
                3: "Noticeably rough or overly stiff throughout.",
                4: "Readable in spots, but pulled me out too often.",
                5: "Plain and serviceable—nothing distracting, nothing sparkly.",
                6: "Smooth enough with occasional standout lines or humor.",
                7: "Clean, engaging voice that kept scenes flowing nicely.",
                8: "Sharp, evocative writing with lines I genuinely savored.",
                9: "Effortless craft—every chapter had real rhythm and personality.",
                10: "Highlighted half the book; prose felt tailor-made for my brain.",
            ]
        ),
        .p: CawpileSlotGuide(
            slot: .p,
            variant: .fiction,
            name: "Plot",
            shortPrompt: "Did the story hold together and move?",
            plainExplanation: "Plot looks at pacing, structure, and payoff. Whether it's a fast thriller or a gentle slice-of-life arc, did things build naturally and land in a satisfying way?",
            notToOverthink: "Cozy, low-stakes books don't need explosions—small arcs still count as plot.",
            reflectionQuestions: [
                "Did any stretch drag for way too long or rush past the good part?",
                "Did the ending feel earned by what came before?",
                "Looking back, does the whole arc feel cohesive?",
            ],
            vibeLabels: [
                .low: .init(title: "Meandering or messy", subtitle: "Lost the thread or flat payoff"),
                .mid: .init(title: "Mostly worked", subtitle: "A saggy middle or quick ending"),
                .high: .init(title: "Tight and satisfying", subtitle: "Great pacing and landing"),
            ],
            scoreAnchors: [
                1: "Felt aimless or incoherent from start to finish.",
                2: "Major pacing breakdowns or completely dropped threads.",
                3: "Long stretches where nothing seemed to matter or connect.",
                4: "Had a neat premise, but tripped over its own middle or ending.",
                5: "Okay story arc—predictable or a little uneven in places.",
                6: "Decent momentum with one slow patch or slightly rushed close.",
                7: "Well-paced overall and delivered a satisfying conclusion.",
                8: "Smart build-up, strong turning points, clean payoff.",
                9: "Compellingly structured—barely a wasted scene anywhere.",
                10: "Masterclass pacing; every thread snapped together brilliantly.",
            ]
        ),
        .i: CawpileSlotGuide(
            slot: .i,
            variant: .fiction,
            name: "Intrigue",
            shortPrompt: "Did you actually want to keep reading?",
            plainExplanation: "Intrigue is the page-turner pull—curiosity, mystery, emotional tension, or simply wanting to spend one more chapter in the story before going to sleep.",
            notToOverthink: "A low-key book you stayed curious about every evening still scores high.",
            reflectionQuestions: [
                "Did you think about what might happen next when you put it down?",
                "Did you find yourself sneaking 'just one more chapter'?",
                "How hard was it to pick the book back up after a break?",
            ],
            vibeLabels: [
                .low: .init(title: "Hard to pick up", subtitle: "Kept drifting or checking progress"),
                .mid: .init(title: "Steady interest", subtitle: "Fine once I started reading"),
                .high: .init(title: "Couldn't stop", subtitle: "Kept sneaking extra chapters"),
            ],
            scoreAnchors: [
                1: "Felt like a chore every single time I opened it.",
                2: "Skimmed just to be done; very little curiosity left.",
                3: "Struggled to remember why I should turn the next page.",
                4: "Mild interest occasionally, mostly easy to abandon.",
                5: "Pleasant enough when reading, didn't pull me back eagerly.",
                6: "Picked up nicely in the second half; steadily engaging.",
                7: "Looked forward to reading time most days.",
                8: "Strong hook—regularly read past my stopping point.",
                9: "Genuinely gripping; thought about it while doing chores.",
                10: "Unputdownable—wrecked my bedtime and loved every second.",
            ]
        ),
        .l: CawpileSlotGuide(
            slot: .l,
            variant: .fiction,
            name: "Logic",
            shortPrompt: "Did the world and its people make sense?",
            plainExplanation: "Logic doesn't mean 'realistic'—magic and sci-fi are completely welcome! It means internal consistency: did the book play by its own rules and avoid jarring plot holes?",
            notToOverthink: "Tiny nitpicks you only notice later don't need to tank the score.",
            reflectionQuestions: [
                "Did any twist rely on someone suddenly forgetting basic sense?",
                "Did the world's rules (magic, tech, mystery clues) stay consistent?",
                "When you finished, did anything feel unfairly contrived?",
            ],
            vibeLabels: [
                .low: .init(title: "Broke its own rules", subtitle: "Plot holes kept popping out"),
                .mid: .init(title: "Mostly believable", subtitle: "One or two small leaps"),
                .high: .init(title: "Watertight", subtitle: "Everything clicked cleanly"),
            ],
            scoreAnchors: [
                1: "Nothing held up—constantly contradicted its own setup.",
                2: "Characters acted absurdly just to force the ending.",
                3: "Frequent convenient coincidences and glaring holes.",
                4: "Had to suspend way more disbelief than the story earned.",
                5: "A few wobbly moments, easy enough to shrug past.",
                6: "Minor loose ends or contrived beats, otherwise sound.",
                7: "Consistent world and believable motivations almost throughout.",
                8: "Thoughtful cause-and-effect; setups paid off cleanly.",
                9: "Impressively tight logic—even details in chapter one lined up.",
                10: "Seamless internal consistency; every twist felt inevitable.",
            ]
        ),
        .e: CawpileSlotGuide(
            slot: .e,
            variant: .fiction,
            name: "Enjoyment",
            shortPrompt: "Plain and simple: how much did you enjoy it?",
            plainExplanation: "This is your gut-check slot. No defending, no being 'objective.' A messy book you had a blast reading can score a 9 here, and a technically impressive book that left you cold can score a 4.",
            notToOverthink: "Go with the first feeling in your chest right after finishing.",
            reflectionQuestions: [
                "Are you glad you spent your time reading this book?",
                "If a friend asked 'was it fun/moving/worth it?', what pops out first?",
                "Did the vibe match what you wanted right now?",
            ],
            vibeLabels: [
                .low: .init(title: "Glad it's over", subtitle: "Just wasn't for me"),
                .mid: .init(title: "A good time", subtitle: "Enjoyed it without obsession"),
                .high: .init(title: "Loved it", subtitle: "Genuine joy or big feelings"),
            ],
            scoreAnchors: [
                1: "Active dislike—I wish I could un-read those hours.",
                2: "Almost nothing clicked for me personally.",
                3: "Mostly meh or frustrating; rare flashes of fun.",
                4: "Fine to try, definitely wouldn't pick it up again.",
                5: "Neutral pleasant—nice palette cleanser, totally okay.",
                6: "Solidly enjoyable; glad I read it once.",
                7: "Really good time—I'd happily recommend it to the right friend.",
                8: "Loved reading this; it hit the exact right note.",
                9: "Huge favorite energy—probably recommending it all month.",
                10: "Pure magic—my brain is permanently happier having read it.",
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
            plainExplanation: "Credibility asks whether the author backed up their claims honestly—with sources, lived experience, citations, or clear caveats about what's still uncertain.",
            notToOverthink: "Memoirs earn credibility through honesty and self-awareness, not footnotes.",
            reflectionQuestions: [
                "Did claims feel grounded instead of exaggerated for headlines?",
                "Were sources, studies, or limits acknowledged clearly?",
                "Did you trust the author as a fair guide to this topic?",
            ],
            vibeLabels: [
                .low: .init(title: "Shaky claims", subtitle: "Felt anecdotal or overstated"),
                .mid: .init(title: "Reasonably solid", subtitle: "Mostly trustworthy with gaps"),
                .high: .init(title: "Deeply grounded", subtitle: "Transparent and well sourced"),
            ],
            scoreAnchors: [
                1: "Claims felt misleading, sloppy, or unsupported.",
                2: "Heavy cherry-picking with very little real evidence.",
                3: "Vague sourcing—mostly opinion dressed up as fact.",
                4: "Some solid facts, too many questionable leaps.",
                5: "Adequate baseline research; a few claims felt thin.",
                6: "Trustworthy overall, even if it skipped some nuance.",
                7: "Well researched with clear references and fair framing.",
                8: "Thorough, transparent sourcing that inspired real confidence.",
                9: "Rigorous and nuanced—even addressed opposing viewpoints.",
                10: "Gold-standard credibility; I'd cite this book without hesitation.",
            ]
        ),
        .a: CawpileSlotGuide(
            slot: .a,
            variant: .nonfiction,
            name: "Authenticity",
            shortPrompt: "Did it say something of its own?",
            plainExplanation: "Authenticity looks for a genuine human voice and fresh perspective. Did the book feel lived-in and original, or like padded filler stretched from a blog post?",
            notToOverthink: "Warm, nerdy enthusiasm counts as strong authenticity.",
            reflectionQuestions: [
                "Could only *this* author have written this exact book?",
                "Did it go deeper than surface-level summaries you've heard before?",
                "Did the voice feel honest instead of overly rehearsed?",
            ],
            vibeLabels: [
                .low: .init(title: "Generic filler", subtitle: "Felt recycled or padded"),
                .mid: .init(title: "Familiar but genuine", subtitle: "Solid take with a few fresh bits"),
                .high: .init(title: "Distinct voice", subtitle: "Fresh, candid, unmistakably real"),
            ],
            scoreAnchors: [
                1: "Felt completely canned or padded out to hit a page count.",
                2: "Mostly tired clichés I could have guessed from the cover.",
                3: "Very surface-level; read like stitched-together articles.",
                4: "Earnest, yet lacked its own angle or depth.",
                5: "Honest overview, even if it trod familiar ground.",
                6: "Several fresh stories or angles kept it feeling human.",
                7: "Genuine perspective and noticeable care for the subject.",
                8: "Distinctive voice with memorable firsthand insight.",
                9: "Candid, original, and deeply resonant throughout.",
                10: "One-of-a-kind perspective I've never encountered anywhere else.",
            ]
        ),
        .w: CawpileSlotGuide(
            slot: .w,
            variant: .nonfiction,
            name: "Writing",
            shortPrompt: "Did the prose and flow work for you?",
            plainExplanation: "Good non-fiction writing makes ideas feel clear without talking down to you. Did the sentences feel crisp, vivid, funny, or soothing to read?",
            notToOverthink: "Accessible plain language often beats dense academic prose.",
            reflectionQuestions: [
                "Were complex ideas explained smoothly without jargon overload?",
                "Did the chapters feel cleanly organized and paced?",
                "Did you enjoy the author's tone as a reading companion?",
            ],
            vibeLabels: [
                .low: .init(title: "Dry or dense", subtitle: "Hard work just to parse sentences"),
                .mid: .init(title: "Clear and steady", subtitle: "Easy enough to follow along"),
                .high: .init(title: "Crisp and engaging", subtitle: "Effortless, lively storytelling"),
            ],
            scoreAnchors: [
                1: "Exhaustingly clunky or buried under impenetrable jargon.",
                2: "Repetitive, overly dry, or confusingly organized.",
                3: "Noticeable textbook stiffness throughout.",
                4: "Manageable, though it took extra effort to focus.",
                5: "Clean, straightforward prose—gets the idea across.",
                6: "Readable and warm with occasional bright phrases.",
                7: "Engaging style that made tricky ideas feel approachable.",
                8: "Sharp, witty, or moving prose I genuinely enjoyed reading.",
                9: "Reads like the best storyteller explaining something wild.",
                10: "Absorbing craft—every chapter sparkled with clarity and voice.",
            ]
        ),
        .p: CawpileSlotGuide(
            slot: .p,
            variant: .nonfiction,
            name: "Personal impact",
            shortPrompt: "Did it change how you think or act?",
            plainExplanation: "This measures whether the book left a mark—new curiosity, a practical shift, emotional validation, or simply a cooler lens on the world around you.",
            notToOverthink: "A fun fact you're excited to tell friends still counts as impact!",
            reflectionQuestions: [
                "Did you learn something that shifted your perspective?",
                "Did it give you a useful framework, tool, or language for life?",
                "Will you still reference ideas from it months from now?",
            ],
            vibeLabels: [
                .low: .init(title: "No lasting spark", subtitle: "Already fading from memory"),
                .mid: .init(title: "Neat takeaways", subtitle: "A few good points to keep"),
                .high: .init(title: "Stuck with me", subtitle: "Genuinely shifted my lens"),
            ],
            scoreAnchors: [
                1: "Left zero impression—nothing new or resonant landed.",
                2: "Barely remembered a takeaway a day later.",
                3: "One minor trivia fact, otherwise unchanged.",
                4: "Interesting enough in the moment, unlikely to stick.",
                5: "Confirmed a few things I already thought with nice phrasing.",
                6: "Learned several genuinely neat details worth mentioning.",
                7: "Broadened how I think about the topic in a real way.",
                8: "Sparked new habits, deep curiosity, or lasting insight.",
                9: "Reshaped a belief or gave me language I'll use for years.",
                10: "Life-marking read—my brain has a permanent new bookmark.",
            ]
        ),
        .i: CawpileSlotGuide(
            slot: .i,
            variant: .nonfiction,
            name: "Intrigue",
            shortPrompt: "Did you want to keep reading?",
            plainExplanation: "Even non-fiction has momentum! Did each chapter make you curious about the next puzzle, story, or discovery—or did reading feel like homework?",
            notToOverthink: "It's fine to dip in slowly as long as you were glad to return.",
            reflectionQuestions: [
                "Did you feel curious about what the next chapter would unpack?",
                "Did you catch yourself telling someone mid-read what you just learned?",
                "Was it easy to jump back into after a pause?",
            ],
            vibeLabels: [
                .low: .init(title: "Felt like homework", subtitle: "Kept stalling between chapters"),
                .mid: .init(title: "Moderately curious", subtitle: "Easy to pick up in short bursts"),
                .high: .init(title: "Rabbit-hole energy", subtitle: "Couldn't stop learning more"),
            ],
            scoreAnchors: [
                1: "Every chapter felt like assigned reading I wanted to skip.",
                2: "Struggled badly to stay focused for more than two pages.",
                3: "Lost momentum quickly after the intro.",
                4: "Dipped in occasionally, mostly skimmed to finish.",
                5: "Pleasant in small doses without urgent pull.",
                6: "Solid curiosity—looked forward to several chapters.",
                7: "Kept me engaged and eager to share cool bits.",
                8: "Pulled me forward almost like a mystery or thriller.",
                9: "Full rabbit-hole mode; kept googling related facts.",
                10: "Couldn't put it down—best kind of brain candy.",
            ]
        ),
        .l: CawpileSlotGuide(
            slot: .l,
            variant: .nonfiction,
            name: "Logic",
            shortPrompt: "Was it clear and well argued?",
            plainExplanation: "Logic asks whether the author's reasoning holds up cleanly—clear structure, fair conclusions, and connections that actually follow from the evidence presented.",
            notToOverthink: "Disagreeing with a thesis doesn't force a low score if it's argued fairly.",
            reflectionQuestions: [
                "Did the conclusions actually match the evidence shown?",
                "Was the argument easy to trace from chapter to chapter?",
                "Did it avoid sloppy generalizations or straw-manning?",
            ],
            vibeLabels: [
                .low: .init(title: "Fuzzy or leaping", subtitle: "Conclusions outran the evidence"),
                .mid: .init(title: "Generally clear", subtitle: "A few oversimplified stretches"),
                .high: .init(title: "Crisp reasoning", subtitle: "Easy to follow and fair"),
            ],
            scoreAnchors: [
                1: "Contradictory, rambling, or full of logical leaps.",
                2: "Repeatedly drew sweeping conclusions from tiny anecdotes.",
                3: "Hard to see how chapters supported the main thesis.",
                4: "Some sound points diluted by sloppy reasoning.",
                5: "Readable structure with a few oversimplified claims.",
                6: "Mostly logical, even where I wanted a tighter proof.",
                7: "Clear flow and well-reasoned takeaways throughout.",
                8: "Lucid, fair-minded structure that builds step by step.",
                9: "Razor-sharp reasoning that welcomed complexity.",
                10: "Exceptionally clear, rigorous, and balanced from page one.",
            ]
        ),
        .e: CawpileSlotGuide(
            slot: .e,
            variant: .nonfiction,
            name: "Enjoyment",
            shortPrompt: "How much did you enjoy reading it?",
            plainExplanation: "Your pure personal enjoyment score—no obligation to match how 'important' the book is supposed to be. Did you have a good time spending hours with it?",
            notToOverthink: "Trust the immediate gut reaction right now.",
            reflectionQuestions: [
                "Are you happy you chose this book over another?",
                "Would you read another book by this author?",
                "Did it energize, comfort, or delight you?",
            ],
            vibeLabels: [
                .low: .init(title: "A slog for me", subtitle: "Relieved to cross it off"),
                .mid: .init(title: "Glad I read it", subtitle: "Worthwhile and pleasant"),
                .high: .init(title: "Total delight", subtitle: "One of my favorite reads"),
            ],
            scoreAnchors: [
                1: "Strongly disliked the experience—glad it's done.",
                2: "Almost never enjoyable despite trying.",
                3: "Mostly tedious with rare bright spots.",
                4: "Fine to skim, wouldn't revisit or recommend.",
                5: "Neutral okay—informative enough, mild enjoyment.",
                6: "Pleasant, worthwhile read I'm glad I completed.",
                7: "Really enjoyable—happy to pass it to a curious friend.",
                8: "Loved spending time with this book.",
                9: "Huge highlight of my reading year.",
                10: "Pure joy from cover to cover—instant classic for me.",
            ]
        ),
    ]
}
