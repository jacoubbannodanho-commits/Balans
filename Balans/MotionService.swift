import Foundation
import CoreMotion

final class MotionService {
    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    var updateInterval: TimeInterval = 1.0 / 50.0 // 50 Hz

    func start(handler: @escaping (_ tiltAngleDegrees: Double) -> Void) {
        stop()
        motionManager.deviceMotionUpdateInterval = updateInterval
        if motionManager.isDeviceMotionAvailable {
            motionManager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: queue) { motion, _ in
                guard let motion = motion else { return }
                // Compute a simple tilt magnitude from pitch and roll in radians -> convert to degrees
                let pitch = motion.attitude.pitch
                let roll = motion.attitude.roll
                let tiltRadians = sqrt(pitch * pitch + roll * roll)
                let tiltDegrees = tiltRadians * 180.0 / .pi
                handler(tiltDegrees)
            }
        }
    }

    func stop() {
        if motionManager.isDeviceMotionActive {
            motionManager.stopDeviceMotionUpdates()
        }
    }
}
