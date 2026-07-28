import SwiftUI

struct ToolFormView: View {
    let tool: Tool
    let subTool: SubTool
    let onGenerate: (String, String) async -> Void

    // Common fields
    @State private var topic = ""
    @State private var level = "Undergraduate Year 1-2"
    @State private var content = ""
    @State private var style = ""
    @State private var wordCount = "1,000 words"
    @State private var citationStyle = "Harvard"
    @State private var subject = "Mathematics"
    @State private var language = "Python"
    @State private var audience = "University Seminar"
    @State private var slideCount = "8 slides"
    @State private var cardCount = "15 cards"
    @State private var docType = "Academic Paper"
    @State private var reviewerPerspective = "Investor / VC perspective"
    @State private var debateMode = "Steel-man the opposing view"

    let levels = ["GCSE / High School", "Undergraduate Year 1-2", "Undergraduate Year 3-4", "Masters / Postgraduate", "PhD / Research"]
    let wordCounts = ["500 words", "750 words", "1,000 words", "1,500 words", "2,000 words", "3,000 words"]
    let citationStyles = ["Harvard", "APA (7th Edition)", "MLA (9th Edition)", "Chicago", "Oxford", "Vancouver", "IEEE"]
    let subjects = ["Mathematics", "Physics", "Chemistry", "Biology", "Computer Science", "Engineering", "Statistics"]
    let languages = ["Python", "Java", "C++", "JavaScript", "R", "MATLAB", "Pseudocode"]
    let audiences = ["University Seminar", "Conference Presentation", "Class Assignment", "Tutorial Group"]
    let slideCounts = ["6 slides", "8 slides", "10 slides", "12 slides", "15 slides"]
    let cardCounts = ["10 cards", "15 cards", "20 cards", "25 cards"]
    let docTypes = ["Academic Paper", "Business Plan", "Contract / Legal Agreement", "Policy Document", "Report", "Grant Application", "White Paper"]
    let reviewerTypes = ["Investor / VC perspective", "Academic assessor", "Bank / Lender perspective", "General critical review"]
    let debateModes = ["Steel-man the opposing view", "Challenge the author thesis", "Identify logical fallacies", "Both sides balanced analysis", "Socratic questioning"]

    var body: some View {
        VStack(spacing: 14) {
            formFields
            generateButton
        }
    }

    @ViewBuilder
    var formFields: some View {
        switch tool {
        case .notes:
            FormCard {
                if subTool.id != "mindmap" {
                    FormTextField(label: "Topic / Subject", placeholder: "e.g. The French Revolution", text: $topic)
                    FormPicker(label: "Study Level", options: levels, selection: $level)
                    FormTextArea(label: subTool.id == "from-upload" ? "Paste Document Text" : "Text to Summarize",
                                 placeholder: "Paste your text, reading or notes here...", text: $content)
                } else {
                    FormTextField(label: "Central Topic", placeholder: "e.g. Climate Change", text: $topic)
                    FormTextArea(label: "Context / Subtopics", placeholder: "What aspects do you want covered?", text: $content)
                }
            }

        case .essay:
            FormCard {
                FormTextField(label: "Essay Title / Question", placeholder: "e.g. To what extent did...", text: $topic)
                FormPicker(label: "Academic Level", options: levels, selection: $level)
                FormPicker(label: "Word Count", options: wordCounts, selection: $wordCount)
                FormPicker(label: "Citation Style", options: citationStyles, selection: $citationStyle)
                if subTool.id == "compare" {
                    FormTextField(label: "Second Subject to Compare", placeholder: "e.g. Monetarism", text: $style)
                }
                FormTextArea(label: "Key Arguments / Context (optional)", placeholder: "Any specific points to include...", text: $content)
            }

        case .lecture:
            FormCard {
                FormTextField(label: "Module / Course Name", placeholder: "e.g. Introduction to Macroeconomics", text: $topic)
                FormPicker(label: "Study Level", options: levels, selection: $level)
                FormTextArea(label: "Lecture Transcript / Notes", placeholder: "Paste the lecture transcript, auto-captions or rough notes here...", text: $content)
            }

        case .research:
            FormCard {
                if subTool.id == "thesis" {
                    FormTextField(label: "Essay Topic / Question", placeholder: "e.g. The role of women in WW2", text: $topic)
                    FormTextField(label: "Your Initial Position", placeholder: "e.g. Women's contributions were essential but underrecognised", text: $style)
                } else if subTool.id == "counter" {
                    FormTextArea(label: "Your Main Argument", placeholder: "State your main argument or thesis clearly...", text: $content)
                } else {
                    FormTextField(label: "Research Topic", placeholder: "e.g. Machine learning in medical diagnosis", text: $topic)
                }
                FormPicker(label: "Academic Level", options: levels, selection: $level)
                if subTool.id != "counter" {
                    FormTextArea(label: "Scope / Context", placeholder: "Any specific angles or aspects to cover...", text: $content)
                }
            }

        case .slides:
            FormCard {
                FormTextField(label: "Presentation Topic", placeholder: "e.g. The causes of World War I", text: $topic)
                FormPicker(label: "Audience", options: audiences, selection: $audience)
                FormPicker(label: "Number of Slides", options: slideCounts, selection: $slideCount)
                FormTextArea(label: "Key Content (optional)", placeholder: "Key points or evidence to include...", text: $content)
            }

        case .flash:
            FormCard {
                FormTextField(label: "Topic", placeholder: "e.g. Photosynthesis", text: $topic)
                FormPicker(label: "Level", options: levels, selection: $level)
                FormPicker(label: "Number of Cards", options: cardCounts, selection: $cardCount)
                FormTextArea(label: "Source Material (optional)", placeholder: "Paste source text or leave blank...", text: $content)
            }

        case .citations:
            FormCard {
                FormPicker(label: "Citation Style", options: citationStyles, selection: $citationStyle)
                FormPicker(label: "Document Type", options: docTypes, selection: $docType)
                FormTextArea(label: "Source Details", placeholder: "Paste all available details: author, title, year, journal, DOI, URL...", text: $content)
            }

        case .stem:
            FormCard {
                if subTool.id == "codelearn" {
                    FormTextField(label: "Topic or Algorithm", placeholder: "e.g. Binary search trees", text: $topic)
                    FormPicker(label: "Programming Language", options: languages, selection: $language)
                    FormPicker(label: "Level", options: levels, selection: $level)
                } else if subTool.id == "problems" {
                    FormPicker(label: "Subject", options: subjects, selection: $subject)
                    FormPicker(label: "Level", options: levels, selection: $level)
                    FormTextArea(label: "Problem Statement", placeholder: "Paste the full problem here with all given values...", text: $content)
                } else if subTool.id == "formulasheet" {
                    FormTextField(label: "Subject / Module", placeholder: "e.g. Thermodynamics", text: $topic)
                    FormPicker(label: "Level", options: levels, selection: $level)
                    FormTextArea(label: "Topics to Cover (optional)", placeholder: "List specific topics or chapters...", text: $content)
                } else {
                    FormTextField(label: "Concept / Topic / Theorem", placeholder: "e.g. Quantum entanglement, Fourier transforms", text: $topic)
                    FormPicker(label: "Academic Level", options: levels, selection: $level)
                }
            }

        case .notebook:
            FormCard {
                if subTool.id == "bizplan" {
                    FormTextField(label: "Analysis Focus", placeholder: "e.g. Evaluate the financial projections", text: $topic)
                    FormPicker(label: "Reviewer Perspective", options: reviewerTypes, selection: $reviewerPerspective)
                } else if subTool.id == "docreview" {
                    FormPicker(label: "Document Type", options: docTypes, selection: $docType)
                    FormTextField(label: "What to Look For", placeholder: "e.g. Identify ambiguous clauses", text: $topic)
                } else if subTool.id == "debate" {
                    FormTextField(label: "Position to Debate", placeholder: "e.g. Argue against the author thesis", text: $topic)
                    FormPicker(label: "Debate Mode", options: debateModes, selection: $debateMode)
                } else {
                    FormTextField(label: "Focus / Objective", placeholder: "e.g. Evaluate the methodology", text: $topic)
                }
                FormTextArea(label: "Paste Your Document", placeholder: "Paste the full document text here. All analysis will be grounded strictly in what you provide.", text: $content)
            }
        }
    }

    var generateButton: some View {
        Button {
            Task { await generate() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                Text("Generate")
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.accent)
            .foregroundStyle(Color.background)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    func generate() async {
        let prompt = buildPrompt()
        let system = PromptEngine.systemPrompt(tool: tool, subTool: subTool.id)
        await onGenerate(prompt, system)
    }

    func buildPrompt() -> String {
        switch tool {
        case .notes:
            if subTool.id == "mindmap" {
                return "Central topic: \(topic). Context: \(content)"
            }
            return "Study level: \(level). Topic: \(topic). Text: \"\"\"\(content)\"\"\""

        case .essay:
            var p = "Essay question: \"\(topic)\". Academic level: \(level). Target length: \(wordCount). Citation style: \(citationStyle)."
            if subTool.id == "compare" && !style.isEmpty { p += " Second subject: \(style)." }
            if !content.isEmpty { p += " Key points: \(content)" }
            return p

        case .lecture:
            return "Module: \(topic). Level: \(level). Transcript: \"\"\"\(content)\"\"\""

        case .research:
            if subTool.id == "counter" {
                return "Argument to challenge: \"\(content)\". Level: \(level)."
            }
            if subTool.id == "thesis" {
                return "Topic: \(topic). Position: \(style). Level: \(level). Evidence: \(content)"
            }
            return "Topic: \(topic). Level: \(level). Scope: \(content)"

        case .slides:
            return "Topic: \(topic). Audience: \(audience). Slides: \(slideCount).\(content.isEmpty ? "" : " Key content: \(content)")"

        case .flash:
            return "Topic: \(topic). Level: \(level). Cards: \(cardCount).\(content.isEmpty ? "" : " Source: \(content)")"

        case .citations:
            return "Style: \(citationStyle). Source type: \(docType). Details: \(content)"

        case .stem:
            if subTool.id == "codelearn" {
                return "Topic: \(topic). Language: \(language). Level: \(level).\(content.isEmpty ? "" : " Code: \"\"\"\(content)\"\"\"")"
            }
            if subTool.id == "problems" {
                return "Subject: \(subject). Level: \(level). Problem: \"\"\"\(content)\"\"\""
            }
            return "Concept: \(topic). Level: \(level).\(content.isEmpty ? "" : " Context: \(content)")"

        case .notebook:
            var p = ""
            if subTool.id == "bizplan" {
                p = "Analysis focus: \(topic). Reviewer perspective: \(reviewerPerspective)."
            } else if subTool.id == "debate" {
                p = "Position: \(topic). Debate mode: \(debateMode)."
            } else {
                p = "Focus: \(topic)."
            }
            return p + " DOCUMENT:\n\n\"\"\"\(content)\"\"\""
        }
    }
}

// MARK: - Form Components
struct FormCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(14)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct FormTextField: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
                .tracking(1)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .padding(10)
                .background(Color.background)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.border, lineWidth: 1))
        }
    }
}

struct FormTextArea: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
                .tracking(1)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholder)
                        .foregroundStyle(.tertiary)
                        .font(.subheadline)
                        .padding(10)
                }
                TextEditor(text: $text)
                    .frame(minHeight: 100)
                    .font(.subheadline)
                    .padding(6)
                    .scrollContentBackground(.hidden)
            }
            .background(Color.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.border, lineWidth: 1))
        }
    }
}

struct FormPicker: View {
    let label: String
    let options: [String]
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
                .tracking(1)
            Menu {
                ForEach(options, id: \.self) { opt in
                    Button(opt) { selection = opt }
                }
            } label: {
                HStack {
                    Text(selection)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .background(Color.background)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.border, lineWidth: 1))
            }
        }
    }
}
