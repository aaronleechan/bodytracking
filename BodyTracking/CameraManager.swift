//
//  CameraManager.swift
//  BodyTracking
//

import AVFoundation
import Combine

final class CameraManager: NSObject, ObservableObject {

    @Published var sampleBuffer: CMSampleBuffer?
    @Published var cameraPosition: AVCaptureDevice.Position = .back

    let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "com.bodytracking.sessionQueue",
                                             qos: .userInitiated)

    override init() {
        super.init()
        setupSession(position: .back)
    }

    private func setupSession(position: AVCaptureDevice.Position) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.captureSession.beginConfiguration()
            self.captureSession.sessionPreset = .high
            self.captureSession.inputs.forEach { self.captureSession.removeInput($0) }

            guard
                let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
                let input = try? AVCaptureDeviceInput(device: device),
                self.captureSession.canAddInput(input)
            else { self.captureSession.commitConfiguration(); return }

            self.captureSession.addInput(input)

            if !self.captureSession.outputs.contains(self.videoOutput) {
                self.videoOutput.alwaysDiscardsLateVideoFrames = true
                self.videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
                self.videoOutput.setSampleBufferDelegate(self, queue: self.sessionQueue)
                if self.captureSession.canAddOutput(self.videoOutput) {
                    self.captureSession.addOutput(self.videoOutput)
                }
            }

            if let connection = self.videoOutput.connection(with: .video) {
                if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
                connection.isVideoMirrored = (position == .front)
            }
            self.captureSession.commitConfiguration()
        }
    }

    func start() {
        sessionQueue.async { [weak self] in
            guard let self, !self.captureSession.isRunning else { return }
            self.captureSession.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.captureSession.isRunning else { return }
            self.captureSession.stopRunning()
        }
    }

    func switchCamera() {
        let next: AVCaptureDevice.Position = (cameraPosition == .back) ? .front : .back
        DispatchQueue.main.async { self.cameraPosition = next }
        setupSession(position: next)
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let buffer = sampleBuffer
        DispatchQueue.main.async { self.sampleBuffer = buffer }
    }
}
