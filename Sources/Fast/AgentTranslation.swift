import AppKit

/// Uses the same consent, binary discovery and text-only mode as the native
/// commands on selected text. A page cannot choose the CLI or its arguments.
@MainActor
enum AgentTranslation {
    static func confirm(page: URL) throws -> PageTranslation.Translator {
        let choices = AgentPlan.all.filter {
            ["codex", "claude", "gemini"].contains($0.cli) && AgentSetup.connected($0.cli)
        }
        guard !choices.isEmpty else {
            throw TranslationFailure("Connect Codex, Claude Code or Gemini under Settings → AI → Agents first.")
        }
        let defaults = ModelDefaults.shared.pick(.commands)
        let panel = NSAlert()
        panel.messageText = "Translate with a local agent?"
        panel.informativeText = "Send visible paragraphs from \(page.host ?? "this page"), including text loaded as you scroll, to the selected CLI in text-only mode. Its model may process text online and use your plan’s quota."
        let picker = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 330, height: 28), pullsDown: false)
        for plan in choices {
            let model = plan.cli == defaults.cli ? defaults.model : nil
            picker.addItem(withTitle: plan.tool + (model.map { " · " + $0 } ?? ""))
        }
        picker.selectItem(at: choices.firstIndex { $0.cli == defaults.cli } ?? 0)
        panel.accessoryView = picker
        panel.addButton(withTitle: "Translate Page")
        panel.addButton(withTitle: "Cancel")
        guard panel.runModal() == .alertFirstButtonReturn, choices.indices.contains(picker.indexOfSelectedItem)
            else { throw CancellationError() }
        let selected = choices[picker.indexOfSelectedItem]
        let model = selected.cli == defaults.cli ? defaults.model : nil
        let effort = selected.cli == defaults.cli ? defaults.effort : nil
        return { rows, _, language in
            try Task.checkCancellation()
            guard AgentSetup.connected(selected.cli) else {
                throw TranslationFailure("Agent disconnected. Reconnect it under Settings → AI → Agents.")
            }
            let target = TranslationService.language(language, for: .agent)
            let prompt = try TranslationService.agentPrompt(rows.map { $0["text"] ?? "" }, target: target)
            let job = Agents.shared.run(prompt: prompt, cli: selected.cli, model: model, effort: effort,
                                        access: "text", quiet: true, name: "Translation", sealed: true,
                                        resume: nil, strict: true)
            defer { if job.state.live { _ = Agents.shared.stop(job.id) } }
            guard job.textOnly, !job.full else { throw TranslationFailure("Agent text-only mode is unavailable.") }
            for _ in 0..<600 {
                try Task.checkCancellation()
                if !job.state.live {
                    guard job.state == .done else {
                        throw TranslationFailure("\(selected.tool) could not translate. Check sign-in and usage limits.")
                    }
                    let output = try TranslationService.translatedArray(job.result, count: rows.count)
                    return zip(rows, output).compactMap { row, text in
                        guard let id = row["id"] else { return nil }
                        return ["id": id, "text": text]
                    }
                }
                try await Task.sleep(for: .milliseconds(200))
            }
            throw TranslationFailure("\(selected.tool) timed out after two minutes.")
        }
    }
}
