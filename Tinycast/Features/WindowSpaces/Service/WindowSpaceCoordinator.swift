import AppKit

@MainActor
final class WindowSpaceCoordinator {
    private let settings: AppSettings
    private let palette: PaletteCoordinator
    private let switcher: SpaceSwitcher
    private let pick: @MainActor (WindowSpaceSelection) async -> UInt64?
    private let dismiss: () -> Void
    private let report: (String) -> Void
    private var operation: Task<Void, Never>?
    private let dragRunner = WindowSpaceDragRunner()

    init(
        settings: AppSettings, palette: PaletteCoordinator, switcher: SpaceSwitcher,
        pick: @escaping @MainActor (WindowSpaceSelection) async -> UInt64?, dismiss: @escaping () -> Void,
        report: @escaping (String) -> Void
    ) {
        self.settings = settings
        self.palette = palette
        self.switcher = switcher
        self.pick = pick
        self.dismiss = dismiss
        self.report = report
    }

    func run(_ command: WindowCommand.ID) {
        switch command {
        case .moveToSpace: show()
        case .moveToPreviousSpace: show(direction: .previous)
        case .moveToNextSpace: show(direction: .next)
        default: return
        }
    }

    private func show(direction: WindowSpaceSelection.Direction? = nil) {
        guard operation == nil, settings.windowManagementEnabled, Permissions.ensureAccessibility()
        else { return }
        let target = palette.isVisible
            ? WindowTarget.behindPalette(ownWindow: palette.previousOwnWindow, app: palette.targetApp)
            : WindowTarget.current()
        guard let target, let captured = WindowSpaceTarget(target) else {
            report(String(localized: "Select a window on a regular desktop first."))
            return
        }
        guard direction != nil || WindowSpaceAccess.isAvailable else {
            report(String(localized: "Moving windows between Spaces is unavailable on this macOS build."))
            return
        }
        let desktopIDs = display(for: captured)?.desktops.map(\.id) ?? []
        let directDestination = direction.flatMap {
            WindowSpaceSelection.neighbor(in: desktopIDs, sourceID: captured.sourceID, direction: $0)
        }
        if direction != nil, directDestination == nil { return }
        guard let selection = WindowSpaceSelection(desktopIDs: desktopIDs, sourceID: captured.sourceID) else {
            report(String(localized: "Add another desktop in Mission Control first."))
            return
        }
        if palette.isVisible { palette.hidePalette(restoreFocus: false) }
        operation = Task { [weak self] in
            guard let self else { return }
            defer { operation = nil }
            guard !Task.isCancelled, settings.windowManagementEnabled else { return }
            let destination: UInt64?
            if let directDestination {
                destination = directDestination
            } else {
                destination = await pick(selection)
            }
            guard let destination, !Task.isCancelled,
                settings.windowManagementEnabled else { return }
            do {
                try validate(captured, selection: selection, destination: destination, beforeMove: true)
                if directDestination != nil {
                    try await dragRunner.move(captured, to: destination) { settings.windowManagementEnabled }
                    try await WindowSpaceAccess.verify(windowID: captured.windowID, on: destination)
                    captured.restorePosition()
                } else {
                    try await WindowSpaceAccess.move(windowID: captured.windowID, to: destination)
                    try validate(captured, selection: selection, destination: destination, beforeMove: false)
                    try await follow(captured, destination: destination)
                }
                try validate(captured, selection: selection, destination: destination, beforeMove: false)
                captured.focus()
                try await WindowSpaceAccess.verify(windowID: captured.windowID, on: destination)
                try Task.checkCancellation()
                guard self.display(for: captured)?.currentID == destination else {
                    throw Failure.follow
                }
            } catch is CancellationError {
            } catch {
                if !Task.isCancelled { report(error.localizedDescription) }
            }
        }
    }

    func stop() {
        operation?.cancel()
        dragRunner.stop()
        dismiss()
    }

    func applyEnabled() {
        if !settings.windowManagementEnabled { stop() }
    }

    private func display(for target: WindowSpaceTarget) -> WindowSpaceAccess.Display? {
        WindowSpaceAccess.displays().first { $0.uuid == target.displayUUID }
    }

    private func validate(
        _ target: WindowSpaceTarget, selection: WindowSpaceSelection, destination: UInt64,
        beforeMove: Bool
    ) throws {
        try Task.checkCancellation()
        guard settings.windowManagementEnabled, target.isAlive,
            let current = display(for: target),
            selection.contains(destination, in: current.desktops.map(\.id)),
            WindowSpaceAccess.spaces(of: target.windowID) == [beforeMove ? target.sourceID : destination]
        else { throw Failure.changed }
    }

    private func follow(_ target: WindowSpaceTarget, destination: UInt64) async throws {
        for _ in 0..<32 {
            try Task.checkCancellation()
            guard settings.windowManagementEnabled, target.isAlive,
                WindowSpaceAccess.spaces(of: target.windowID) == [destination],
                let display = display(for: target), let current = display.currentID,
                let from = display.spaceIDs.firstIndex(of: current),
                let to = display.spaceIDs.firstIndex(of: destination)
            else { throw Failure.changed }
            if current == destination { return }
            await switcher.step(from < to ? .next : .previous, at: target.gestureLocation)
            let deadline = ContinuousClock.now + .seconds(2)
            repeat {
                try await Task.sleep(for: .milliseconds(50))
                if self.display(for: target)?.currentID != current { break }
            } while ContinuousClock.now < deadline
            guard self.display(for: target)?.currentID != current else { throw Failure.follow }
        }
        throw Failure.follow
    }

    private enum Failure: LocalizedError {
        case changed
        case follow

        var errorDescription: String? {
            switch self {
            case .changed:
                String(localized: "The window or its Spaces changed. Try moving the window again.")
            case .follow:
                String(localized: "The window moved, but macOS could not switch to its Space.")
            }
        }
    }
}
