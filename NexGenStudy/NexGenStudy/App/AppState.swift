import SwiftUI
import Combine

class AppState: ObservableObject {
    static let shared = AppState()

    @Published var selectedTool: Tool = .notes
    @Published var selectedSubTool: String = "from-text"
    @Published var isBusy: Bool = false
    @Published var toastMessage: String? = nil

    func showToast(_ message: String) {
        toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            self.toastMessage = nil
        }
    }
}

enum Tool: String, CaseIterable, Identifiable {
    case notes      = "Study Notes"
    case essay      = "Essay Writer"
    case lecture    = "Lecture Summary"
    case research   = "Research"
    case slides     = "Presentations"
    case flash      = "Flashcards"
    case citations  = "Citations"
    case stem       = "STEM"
    case notebook   = "NexGen Notebook"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .notes:     return "note.text"
        case .essay:     return "pencil.and.outline"
        case .lecture:   return "mic.fill"
        case .research:  return "magnifyingglass"
        case .slides:    return "chart.bar.doc.horizontal"
        case .flash:     return "bolt.fill"
        case .citations: return "book.closed.fill"
        case .stem:      return "flask.fill"
        case .notebook:  return "testtube.2"
        }
    }

    var color: Color {
        switch self {
        case .notes:     return .accent
        case .essay:     return Color(hex: "4A9EFF")
        case .lecture:   return Color(hex: "FF6B6B")
        case .research:  return Color(hex: "4ECDC4")
        case .slides:    return Color(hex: "FFB830")
        case .flash:     return Color(hex: "FF9F43")
        case .citations: return Color(hex: "A29BFE")
        case .stem:      return Color(hex: "00C896")
        case .notebook:  return Color(hex: "9B79FF")
        }
    }

    var requiresResearcher: Bool {
        return self == .notebook
    }

    var subTools: [SubTool] {
        switch self {
        case .notes:
            return [
                SubTool(id: "from-text",   label: "Notes from Text",   icon: "doc.text"),
                SubTool(id: "from-upload", label: "Notes from Upload",  icon: "paperclip"),
                SubTool(id: "mindmap",     label: "Concept Map",        icon: "brain")
            ]
        case .essay:
            return [
                SubTool(id: "academic",  label: "Academic Essay",       icon: "book"),
                SubTool(id: "critique",  label: "Critical Analysis",    icon: "pencil"),
                SubTool(id: "compare",   label: "Compare & Contrast",   icon: "arrow.left.arrow.right"),
                SubTool(id: "personal",  label: "Personal Statement",   icon: "person"),
                SubTool(id: "proposal",  label: "Research Proposal",    icon: "list.clipboard")
            ]
        case .lecture:
            return [SubTool(id: "lecture", label: "Lecture Summary", icon: "waveform")]
        case .research:
            return [
                SubTool(id: "lit",     label: "Literature Review",   icon: "books.vertical"),
                SubTool(id: "argue",   label: "Argument Mapping",    icon: "scale.3d"),
                SubTool(id: "counter", label: "Counterarguments",    icon: "questionmark.bubble"),
                SubTool(id: "thesis",  label: "Thesis Statement",    icon: "target")
            ]
        case .slides:
            return [SubTool(id: "slides", label: "Build Presentation", icon: "rectangle.on.rectangle")]
        case .flash:
            return [SubTool(id: "flash", label: "Generate Flashcards", icon: "bolt.circle")]
        case .citations:
            return [SubTool(id: "cite", label: "Format Citations", icon: "quote.bubble")]
        case .stem:
            return [
                SubTool(id: "explain",      label: "Concept Explainer", icon: "lightbulb"),
                SubTool(id: "problems",     label: "Problem Solver",    icon: "plus.circle"),
                SubTool(id: "proofguide",   label: "Proof Guide",       icon: "checkmark.seal"),
                SubTool(id: "labdesign",    label: "Lab Design",        icon: "eyedropper"),
                SubTool(id: "codelearn",    label: "Code & Algorithms", icon: "chevron.left.forwardslash.chevron.right"),
                SubTool(id: "formulasheet", label: "Formula Sheet",     icon: "function")
            ]
        case .notebook:
            return [
                SubTool(id: "research",   label: "Research Critique",      icon: "bubble.left.and.bubble.right"),
                SubTool(id: "bizplan",    label: "Business Plan Analysis", icon: "briefcase"),
                SubTool(id: "docreview",  label: "Document Review",        icon: "doc.badge.gearshape"),
                SubTool(id: "recommend",  label: "Recommendations",        icon: "star"),
                SubTool(id: "debate",     label: "Academic Debate",        icon: "scale.3d")
            ]
        }
    }
}

struct SubTool: Identifiable {
    let id: String
    let label: String
    let icon: String
}
