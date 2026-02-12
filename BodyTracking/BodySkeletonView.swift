//
//  BodySkeletonView.swift
//  BodyTracking
//

import SwiftUI
import Vision

/// Draws the detected skeleton (joints + bones) on top of the camera preview.
struct BodySkeletonView: View {

    let joints: [VNHumanBodyPoseObservation.JointName: CGPoint]

    var body: some View {
        GeometryReader { geo in
            let size = geo.size

            ZStack {
                // ── Bones (lines between joints) ──────────────────────────
                ForEach(BodyPoseProcessor.bones.indices, id: \.self) { index in
                    let bone = BodyPoseProcessor.bones[index]
                    if
                        let start = joints[bone.0],
                        let end   = joints[bone.1]
                    {
                        Path { path in
                            path.move(to: point(start, in: size))
                            path.addLine(to: point(end, in: size))
                        }
                        .stroke(.green, lineWidth: 3)
                    }
                }

                // ── Joint dots ────────────────────────────────────────────
                ForEach(Array(joints.values.enumerated()), id: \.offset) { _, normalised in
                    let pt = point(normalised, in: size)
                    Circle()
                        .fill(.yellow)
                        .frame(width: 10, height: 10)
                        .position(pt)
                }
            }
        }
    }

    // MARK: - Helpers

    /// Converts a Vision normalised point (0…1) to view-space coordinates.
    private func point(_ normalised: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: normalised.x * size.width,
                y: normalised.y * size.height)
    }
}
