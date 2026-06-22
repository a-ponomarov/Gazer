
import ARKit
import CoreMedia
import Foundation
import RealityKit
import SwiftUI

struct ARViewContainer: UIViewRepresentable {

  weak var delegate: (any FaceTrackingSessionRouting)?
  var delegateQueue: DispatchQueue?
  var isSessionRunning: Bool
  var sessionRestartRequestID: Int
  var sessionReactivationRequestID: Int
  var isRecording: Bool
  var isFacePointsOverlayEnabled: Bool

  func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  func makeUIView(context: Context) -> ARView {
    let arView = ARView(frame: .zero)
    context.coordinator.arView = arView

    guard ARFaceTrackingConfiguration.isSupported else {
      return arView
    }

    updateSession(for: arView, coordinator: context.coordinator)

    return arView
  }

  func updateUIView(_ uiView: ARView, context: Context) {
    context.coordinator.arView = uiView
    context.coordinator.updateRoutingState(
      externalDelegate: delegate,
      externalDelegateQueue: delegateQueue,
      isRecording: isRecording
    )
    context.coordinator.setFacePointsOverlayEnabled(isFacePointsOverlayEnabled)
    updateSession(for: uiView, coordinator: context.coordinator)
  }

  static func dismantleUIView(_ uiView: ARView, coordinator: Coordinator) {
    uiView.session.pause()
    uiView.session.delegate = nil
    uiView.scene.anchors.removeAll()
    coordinator.removeFacePointsOverlay()
  }

  nonisolated final class Coordinator: NSObject, ARSessionDelegate {

    weak var arView: ARView?
    var isSessionRunning = false
    var sessionRestartRequestID = 0
    var sessionReactivationRequestID = 0
    let sessionDelegateQueue = DispatchQueue(
      label: "au.gazer.ARSessionCallbacks",
      qos: .userInteractive
    )

    private let state = CoordinatorState()
    private var facePointsOverlay: AnchorEntity?
    private var pointEntities: [(index: Int, entity: ModelEntity)] = []
    private var lineEntities: [(startIndex: Int, endIndex: Int, entity: ModelEntity)] = []
    private let eyeContourVertexIndexLoops = [
      Array(1061...1084),
      Array(1085...1108),
    ]

    private var eyeContourVertexIndices: [Int] {
      eyeContourVertexIndexLoops.flatMap(\.self)
    }

    func updateRoutingState(
      externalDelegate: (any FaceTrackingSessionRouting)?,
      externalDelegateQueue: DispatchQueue?,
      isRecording: Bool
    ) {
      state.update(
        externalDelegate: externalDelegate,
        externalDelegateQueue: externalDelegateQueue,
        isRecording: isRecording
      )
    }

    @MainActor
    func setFacePointsOverlayEnabled(_ isEnabled: Bool) {
      let didChange = state.setFacePointsOverlayEnabled(isEnabled)

      guard didChange else {
        return
      }

      if isEnabled {
        guard let faceAnchor = arView?.session.currentFrame?.anchors.compactMap({ $0 as? ARFaceAnchor }).first else {
          return
        }

        addFacePointsOverlay(for: faceAnchor)
      } else {
        removeFacePointsOverlay()
      }
    }

    nonisolated func removeFacePointsOverlay() {
      let safeSelf = UnsafeSendable(self)
      Task { @MainActor [safeSelf] in
        safeSelf.value.removeFacePointsOverlayOnMain()
      }
    }

    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
      guard let faceAnchor = anchors.first(where: { $0 is ARFaceAnchor }) as? ARFaceAnchor else {
        return
      }

      guard isFacePointsOverlayEnabled else {
        return
      }

      let safeSelf = UnsafeSendable(self)
      let safeFaceAnchor = UnsafeSendable(faceAnchor)
      Task { @MainActor [safeSelf, safeFaceAnchor] in
        guard safeSelf.value.isFacePointsOverlayEnabled else {
          return
        }

        safeSelf.value.addFacePointsOverlay(for: safeFaceAnchor.value)
      }
    }

    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
      guard let faceAnchor = anchors.first(where: { $0 is ARFaceAnchor }) as? ARFaceAnchor else {
        return
      }

      let eyeLook = faceAnchor.eyeLook
      forwardToExternalDelegate { delegate in
        delegate.sessionDidUpdateEyeLook(eyeLook)
      }

      guard isFacePointsOverlayEnabled else {
        return
      }

      let safeSelf = UnsafeSendable(self)
      let safeFaceAnchor = UnsafeSendable(faceAnchor)
      Task { @MainActor [safeSelf, safeFaceAnchor] in
        guard safeSelf.value.isFacePointsOverlayEnabled else {
          return
        }

        safeSelf.value.updateFacePointPositions(for: safeFaceAnchor.value)
      }
    }

    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
      guard anchors.contains(where: { $0 is ARFaceAnchor }) else {
        return
      }

      removeFacePointsOverlay()
    }

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
      let timestamp = frame.timestamp
      forwardToExternalDelegate { delegate in
        delegate.sessionDidUpdateVideoFrameAvailability(timestamp: timestamp)
      }

      let shouldRecord = state.recordFrameTimestamp(timestamp)
      guard shouldRecord else {
        return
      }

      let capturedImage = frame.capturedImage.retained()
      let didForwardFrame = forwardToExternalDelegate { delegate in
        defer { capturedImage.release() }

        delegate.sessionDidUpdateVideoFrame(timestamp: timestamp, capturedImage: capturedImage)
      }
      if !didForwardFrame {
        capturedImage.release()
      }
    }

    func session(_ session: ARSession, didOutputAudioSampleBuffer audioSampleBuffer: CMSampleBuffer) {
      forwardToExternalDelegate { delegate in
        delegate.sessionDidUpdateAudioSampleAvailability()
      }

      let timestamp = state.audioTimestampIfRecording()
      guard let timestamp else {
        return
      }

      let retainedAudioSampleBuffer = UnsafeSendable(audioSampleBuffer.retained())
      let didForwardSample = forwardToExternalDelegate { delegate in
        defer { retainedAudioSampleBuffer.value.release() }

        delegate.sessionDidOutputAudioSampleBuffer(
          retainedAudioSampleBuffer.value,
          timestamp: timestamp
        )
      }
      if !didForwardSample {
        retainedAudioSampleBuffer.value.release()
      }
    }

    func sessionWasInterrupted(_ session: ARSession) {
      state.setSessionInterrupted(true)
      forwardToExternalDelegate { delegate in
        delegate.sessionWasInterrupted()
      }
    }

    func sessionInterruptionEnded(_ session: ARSession) {
      state.setSessionInterrupted(false)
      restartSession(session)
      forwardToExternalDelegate { delegate in
        delegate.sessionInterruptionEnded()
      }
    }

    func session(_ session: ARSession, didFailWithError error: any Error) {
      forwardToExternalDelegate { delegate in
        delegate.sessionDidFail(with: error)
      }
    }

    private var isFacePointsOverlayEnabled: Bool {
      state.isFacePointsOverlayEnabled
    }

    @MainActor
    private func addFacePointsOverlay(for faceAnchor: ARFaceAnchor) {
      removeFacePointsOverlayOnMain()

      let overlay = AnchorEntity(anchor: faceAnchor)
      let pointMesh = MeshResource.generateSphere(radius: 0.0004)
      let lineMesh = MeshResource.generateCylinder(height: 1, radius: 0.00015)
      let pointMaterial = SimpleMaterial(color: .black, isMetallic: true)
      let lineMaterial = SimpleMaterial(color: .black, isMetallic: true)
      let vertices = faceAnchor.geometry.vertices
      let points = eyeContourVertexIndices.compactMap { index -> (index: Int, entity: ModelEntity)? in
        guard vertices.indices.contains(index) else {
          return nil
        }

        let vertex = vertices[index]
        let point = ModelEntity(mesh: pointMesh, materials: [pointMaterial])
        point.position = SIMD3<Float>(vertex.x, vertex.y, vertex.z)
        overlay.addChild(point)
        return (index, point)
      }
      let lines = eyeContourLineSegments().compactMap { segment -> (startIndex: Int, endIndex: Int, entity: ModelEntity)? in
        guard vertices.indices.contains(segment.startIndex),
              vertices.indices.contains(segment.endIndex) else {
          return nil
        }

        let line = ModelEntity(mesh: lineMesh, materials: [lineMaterial])
        updateLineEntity(
          line,
          from: vertices[segment.startIndex],
          to: vertices[segment.endIndex]
        )
        overlay.addChild(line)
        return (segment.startIndex, segment.endIndex, line)
      }

      facePointsOverlay = overlay
      pointEntities = points
      lineEntities = lines
      arView?.scene.addAnchor(overlay)
    }

    @MainActor
    private func updateFacePointPositions(for faceAnchor: ARFaceAnchor) {
      let vertices = faceAnchor.geometry.vertices
      for (index, point) in pointEntities where vertices.indices.contains(index) {
        let vertex = vertices[index]
        point.position = SIMD3<Float>(vertex.x, vertex.y, vertex.z)
      }

      for (startIndex, endIndex, line) in lineEntities
      where vertices.indices.contains(startIndex) && vertices.indices.contains(endIndex) {
        updateLineEntity(line, from: vertices[startIndex], to: vertices[endIndex])
      }
    }

    private func eyeContourLineSegments() -> [(startIndex: Int, endIndex: Int)] {
      eyeContourVertexIndexLoops.flatMap { indices -> [(startIndex: Int, endIndex: Int)] in
        guard let firstIndex = indices.first else {
          return []
        }

        let adjacentSegments = zip(indices, indices.dropFirst()).map { startIndex, endIndex in
          (startIndex: startIndex, endIndex: endIndex)
        }
        guard let lastIndex = indices.last else {
          return adjacentSegments
        }

        return adjacentSegments + [(startIndex: lastIndex, endIndex: firstIndex)]
      }
    }

    @MainActor
    private func updateLineEntity(
      _ line: ModelEntity,
      from startVertex: SIMD3<Float>,
      to endVertex: SIMD3<Float>
    ) {
      let start = SIMD3<Float>(startVertex.x, startVertex.y, startVertex.z)
      let end = SIMD3<Float>(endVertex.x, endVertex.y, endVertex.z)
      let delta = end - start
      let length = simd_length(delta)

      guard length > 0 else {
        line.scale = .zero
        return
      }

      line.position = (start + end) / 2
      line.orientation = simd_quatf(from: [0, 1, 0], to: simd_normalize(delta))
      line.scale = [1, length, 1]
    }

    @MainActor
    private func removeFacePointsOverlayOnMain() {
      facePointsOverlay?.removeFromParent()
      facePointsOverlay = nil
      pointEntities.removeAll()
      lineEntities.removeAll()
    }

    @discardableResult
    private func forwardToExternalDelegate(_ action: @escaping (any FaceTrackingSessionRouting) -> Void) -> Bool {
      guard let routing = state.routing else {
        return false
      }

      guard let externalDelegateQueue = routing.externalDelegateQueue else {
        action(routing.externalDelegate)
        return true
      }

      let safeAction = UnsafeSendable(action)
      let safeExternalDelegate = UnsafeSendable(routing.externalDelegate)
      externalDelegateQueue.async {
        safeAction.value(safeExternalDelegate.value)
      }
      return true
    }

    @MainActor
    func stopSession(_ session: ARSession) {
      session.pause()
      session.delegate = nil
      arView?.scene.anchors.removeAll()
      removeFacePointsOverlay()
    }

    func restartSession(_ session: ARSession) {
      let configuration = ARFaceTrackingConfiguration()
      configuration.providesAudioData = true
      session.delegateQueue = sessionDelegateQueue
      session.delegate = self
      session.run(configuration, options: .removeExistingAnchors)
    }

    @MainActor
    func reactivateSession(_ session: ARSession) {
      stopSession(session)
      restartSession(session)
    }

  }

  private func updateSession(for arView: ARView, coordinator: Coordinator) {
    guard ARFaceTrackingConfiguration.isSupported else {
      return
    }

    coordinator.updateRoutingState(
      externalDelegate: delegate,
      externalDelegateQueue: delegateQueue,
      isRecording: isRecording
    )
    coordinator.setFacePointsOverlayEnabled(isFacePointsOverlayEnabled)

    let shouldChangeRunningState = coordinator.isSessionRunning != isSessionRunning
    let shouldRestartRunningSession = coordinator.isSessionRunning
      && isSessionRunning
      && coordinator.sessionRestartRequestID != sessionRestartRequestID
    let shouldReactivateRunningSession = coordinator.isSessionRunning
      && isSessionRunning
      && coordinator.sessionReactivationRequestID != sessionReactivationRequestID

    guard shouldChangeRunningState || shouldRestartRunningSession || shouldReactivateRunningSession else {
      return
    }

    coordinator.isSessionRunning = isSessionRunning
    coordinator.sessionRestartRequestID = sessionRestartRequestID
    coordinator.sessionReactivationRequestID = sessionReactivationRequestID

    if shouldReactivateRunningSession {
      coordinator.reactivateSession(arView.session)
    } else if isSessionRunning {
      coordinator.restartSession(arView.session)
    } else {
      coordinator.stopSession(arView.session)
    }
  }

}

nonisolated private extension CMSampleBuffer {

  func retained() -> CMSampleBuffer {
    _ = Unmanaged.passUnretained(self).retain()
    return self
  }

  func release() {
    Unmanaged.passUnretained(self).release()
  }

}

nonisolated private extension CVPixelBuffer {

  func retained() -> CVPixelBuffer {
    _ = Unmanaged.passUnretained(self).retain()
    return self
  }

  func release() {
    Unmanaged.passUnretained(self).release()
  }

}

nonisolated private struct CoordinatorRouting {
  let externalDelegate: any FaceTrackingSessionRouting
  let externalDelegateQueue: DispatchQueue?
}

nonisolated private final class CoordinatorState {

  var routing: CoordinatorRouting? {
    lock.withLock {
      guard let _externalDelegate else {
        return nil
      }

      return CoordinatorRouting(
        externalDelegate: _externalDelegate,
        externalDelegateQueue: _externalDelegateQueue
      )
    }
  }

  var isFacePointsOverlayEnabled: Bool {
    lock.withLock { _isFacePointsOverlayEnabled }
  }

  func audioTimestampIfRecording() -> TimeInterval? {
    lock.withLock {
      guard _isRecording, !_isSessionInterrupted else {
        return nil
      }

      return _lastFrameTimestamp
    }
  }

  private let lock = NSLock()
  private weak var _externalDelegate: (any FaceTrackingSessionRouting)?
  private var _externalDelegateQueue: DispatchQueue?
  private var _isRecording = false
  private var _isSessionInterrupted = false
  private var _isFacePointsOverlayEnabled = false
  private var _lastFrameTimestamp: TimeInterval?

  func update(
    externalDelegate: (any FaceTrackingSessionRouting)?,
    externalDelegateQueue: DispatchQueue?,
    isRecording: Bool
  ) {
    lock.withLock {
      _externalDelegate = externalDelegate
      _externalDelegateQueue = externalDelegateQueue
      _isRecording = isRecording
    }
  }

  func setFacePointsOverlayEnabled(_ isEnabled: Bool) -> Bool {
    lock.withLock {
      guard _isFacePointsOverlayEnabled != isEnabled else {
        return false
      }

      _isFacePointsOverlayEnabled = isEnabled
      return true
    }
  }

  func recordFrameTimestamp(_ timestamp: TimeInterval) -> Bool {
    lock.withLock {
      guard !_isSessionInterrupted else {
        return false
      }

      _lastFrameTimestamp = timestamp
      return _isRecording
    }
  }

  func setSessionInterrupted(_ isInterrupted: Bool) {
    lock.withLock {
      _isSessionInterrupted = isInterrupted
      _lastFrameTimestamp = nil
    }
  }

}
