import CoreHaptics
import UIKit

enum Haptics {
    private static var engine: CHHapticEngine?

    static func practiceComplete() {
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            playCoreHaptic()
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    private static func playCoreHaptic() {
        do {
            if engine == nil {
                engine = try CHHapticEngine()
                try engine?.start()
            }
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.55)
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9)
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, sharpness],
                relativeTime: 0
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: 0)
        } catch {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }
}
