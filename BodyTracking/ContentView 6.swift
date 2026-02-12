//
//  ContentView.swift
//  BodyTracking
//
//  Created by aaron chan on 2/11/26.
//

import SwiftUI
import AVFoundation

struct ContentView: View {

    @StateObject private var cameraManager = CameraManager()
    @State private var poseProcessor = BodyPoseProcessor()

    var body: some View {
        ZStack {
            // ── 1. Live camera feed ──────────────────────────────────────
            CameraPreviewView(session: cameraManager.captureSession)
                .ignoresSafeArea()

            // ── 2. Skeleton overlay ──────────────────────────────────────
            BodySkeletonView(joints: poseProcessor.joints)
                .ignoresSafeArea()

            // ── 3. HUD ───────────────────────────────────────────────────
            VStack {
                HStack {
                    Text("Body Tracking")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(.black.opacity(0.5), in: Capsule())

                    Spacer()

                    // ── Camera flip button ───────────────────────────────
                    Button {
                        cameraManager.switchCamera()
                    } label: {
                        Image(systemName: "camera.rotate.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(.black.opacity(0.5), in: Circle())
                    }
                }
                .padding(.horizontal)
                .padding(.top, 60)

                Spacer()

                Text("\(poseProcessor.joints.count) joints detected")
                    .font(.caption)
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(.black.opacity(0.4), in: Capsule())
                    .padding(.bottom, 40)
            }
        }
        .onReceive(cameraManager.$sampleBuffer) { buffer in
            guard let buffer else { return }
            poseProcessor.process(sampleBuffer: buffer)
        }
        .onAppear {
            checkCameraPermission()
        }
        .onDisappear {
            cameraManager.stop()
        }
    }

    // MARK: - Permissions

    private func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            cameraManager.start()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    cameraManager.start()
                }
            }
        default:
            break
        }
    }
}

#Preview {
    ContentView()
}
