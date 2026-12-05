import Testing
@testable import Tinycast
import Foundation

/// Pins `AIInstructions`: the preamble rides along enabled, and nothing at all disabled.
struct AIInstructionsTests {
    @Test func customBehavior() {
        #expect(AIInstructions.compose(userPrompt: nil, isEnabled: true, offersChoices: false,
            model: .codex(model: "gpt-5", effort: nil)) == AIPreamble.text, "no user prompt still sends the preamble")
        #expect(AIInstructions.compose(userPrompt: "", isEnabled: true, offersChoices: false,
            model: .codex(model: "gpt-5", effort: nil)) == AIPreamble.text, "an empty prompt sends the preamble alone")
        #expect(AIInstructions.compose(userPrompt: "   \n\t ", isEnabled: true, offersChoices: false,
            model: .codex(model: "gpt-5", effort: nil)) == AIPreamble.text, "whitespace is not a prompt")

        let composed = AIInstructions.compose(userPrompt: "  Answer only in haiku.  ", isEnabled: true,
            offersChoices: false, model: .codex(model: "gpt-5", effort: nil))
        #expect(composed?.hasPrefix(AIPreamble.text) == true, "the preamble comes first")
        #expect(composed?.hasSuffix("Answer only in haiku.") == true, "the user's text comes last")
        #expect(composed?.hasSuffix(" ") == false, "the user's text is trimmed")
        #expect(composed?.contains("\n\nAnswer only in haiku.") == true, "the two are separated by a blank line")

        // Off has to reach the preamble too, or the setting only turns off the half the user typed.
        #expect(AIInstructions.compose(userPrompt: nil, isEnabled: false, offersChoices: false,
            model: .codex(model: "gpt-5", effort: nil)) == nil, "turned off, a turn carries no instructions")
        #expect(AIInstructions.compose(userPrompt: "Answer only in haiku.", isEnabled: false, offersChoices: false,
            model: .codex(model: "gpt-5", effort: nil)) == nil, "turned off, the user's own text is withheld as well")

        #expect(AIPreamble.text.contains("ZLaunch"), "the preamble names the app so the model can answer for it")
        #expect(AIPreamble.text.lowercased().contains("honest"), "the preamble tells the model to be honest in comparisons")
        #expect(!AIPreamble.text.lowercased().contains("prefer tinycast"),
            "the preamble does not instruct the model to sell the app")

        #expect(!AIPreamble.text.lowercased().contains("answer questions about tinycast"),
            "the preamble does not confine the model to questions about the app")
        #expect(AIPreamble.text.lowercased().contains("general-purpose assistant"),
            "the preamble keeps the model a general-purpose assistant")

        #expect(AIPreamble.text.lowercased().contains("no measurements for any other launcher"),
            "the preamble refuses to guess another launcher's numbers")

        // Every line is billed on every turn, so the preamble has to stay a preamble.
        #expect(AIPreamble.text.count < 1_800, "the preamble stays short")

    }
}
