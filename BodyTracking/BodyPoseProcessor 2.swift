//
//  BodyPoseProcessor.swift
//  BodyTracking
//

import Vision
import CoreImage
import Observation
import AVFoundation

/// Runs VNDetectHumanBodyPoseRequest on each camera frame
/// and publishes the detected joint points in view-space coordinates.
@MainActor
@Observable
final class BodyPoseProcessor {

    // MARK: - Types

    /// A pair of joint names that form a bone/limb to draw.
    typealias BonePair = (VNHumanBodyPoseObservation.JointName,
                          VNHumanBodyPoseObservation.JointName)

    // MARK: - Observable state

    /// Joints keyed by name, in normalised image coordinates (origin top-left, 0…1).
    var joints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]

    // MARK: - Constants

    /// All bones (connected joint pairs) to render as lines.
    static let bones: [BonePair] = [
        // Torso
        (.neck, .leftShoulder),
        (.neck, .rightShoulder),
        (.neck, .root),                 // root = hip centre
        (.leftShoulder, .leftHip),
        (.rightShoulder, .rightHip),
        (.leftHip, .rightHip),
        // Left arm
        (.leftShoulder, .leftElbow),
        (.leftElbow, .leftWrist),
        // Right arm
        (.rightShoulder, .rightElbow),
        (.rightElbow, .rightWrist),
        // Left leg
        (.leftHip, .leftKnee),
        (.leftKnee, .leftAnkle),
        // Right leg
        (.rightHip, .rightKnee),
        (.rightKnee, .rightAnkle),
        // Head
        (.neck, .nose)
    ]

    // MARK: - Init

    nonisolated init() {}

    // MARK: - Private

    // Stored eagerly (not lazy) — required for @Observable compatibility.
    private let requestHandler = VNSequenceRequestHandler()
    private let bodyPoseRequest = VNDetectHumanBodyPoseRequest()

    // MARK: - Processing

    /// Call this with each new CMSampleBuffer from the camera.
    /// Vision work runs on a background task; results are published on the MainActor.
    func process(sampleBuffer: CMSampleBuffer) {
        // Retain the pixel buffer before hopping off the main actor.
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        // Capture request & handler as local lets so they cross the isolation boundary safely.
        let handler = requestHandler
        let request = bodyPoseRequest

        Task.detached(priority: .userInitiated) { [weak self] in
            do {
                try handler.perform([request], on: pixelBuffer)
            } catch {
                print("Body pose request failed: \(error)")
                await MainActor.run { self?.joints = [:] }
                return
            }

            guard let observation = request.results?.first else {
                await MainActor.run { self?.joints = [:] }
                return
            }

            // Build the joints dictionary on the background thread.
            var detectedJoints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
            if let allPoints = try? observation.recognizedPoints(.all) {
                for (name, point) in allPoints where point.confidence > 0.3 {
                    // Vision uses bottom-left origin; flip Y for SwiftUI (top-left origin).
                    detectedJoints[name] = CGPoint(x: point.location.x,
                                                   y: 1 - point.location.y)
                }
            }

            // Publish back on the MainActor.
            let snapshot = detectedJoints
            await MainActor.run { self?.joints = snapshot }
        }
    }
}
