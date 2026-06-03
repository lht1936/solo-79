import Foundation

private class MonitorContext {
    let onEvent: @Sendable () -> Void
    init(onEvent: @Sendable @escaping () -> Void) {
        self.onEvent = onEvent
    }
}

class FileMonitorService: @unchecked Sendable {
    private nonisolated(unsafe) var eventStream: FSEventStreamRef?
    private let monitorQueue = DispatchQueue(label: "com.finderrecentenhancer.filemonitor", qos: .utility)
    private var isMonitoring = false

    var onFilesChanged: (@MainActor () -> Void)?

    func startMonitoring(paths: [String]) {
        guard !isMonitoring else { return }
        isMonitoring = true

        monitorQueue.async { [weak self] in
            self?.setupEventStream(paths: paths)
        }
    }

    func stopMonitoring() {
        guard isMonitoring else { return }
        isMonitoring = false

        monitorQueue.sync { [weak self] in
            self?.teardownEventStream()
        }
    }

    deinit {
        if let stream = eventStream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
        }
    }

    private func setupEventStream(paths: [String]) {
        let ctx = MonitorContext { [weak self] in
            Task { @MainActor in
                self?.onFilesChanged?()
            }
        }

        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passRetained(ctx).toOpaque(),
            retain: { ptr in
                guard let ptr else { return nil }
                return UnsafeRawPointer(Unmanaged.passRetained(ptr.assumingMemoryBound(to: MonitorContext.self).pointee).toOpaque())
            },
            release: { ptr in
                guard let ptr else { return }
                Unmanaged.passUnretained(ptr.assumingMemoryBound(to: MonitorContext.self).pointee).release()
            },
            copyDescription: nil
        )

        let callback: FSEventStreamCallback = { _, clientCallBackInfo, _, _, _, _ in
            guard let info = clientCallBackInfo else { return }
            let ctx = Unmanaged<MonitorContext>.fromOpaque(info).takeUnretainedValue()
            ctx.onEvent()
        }

        guard let stream = FSEventStreamCreate(
            nil,
            callback,
            &context,
            paths as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            2.0,
            UInt32(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagFileEvents)
        ) else {
            Unmanaged<MonitorContext>.fromOpaque(context.info!).release()
            return
        }

        FSEventStreamSetDispatchQueue(stream, monitorQueue)
        FSEventStreamStart(stream)
        self.eventStream = stream
    }

    private func teardownEventStream() {
        guard let stream = eventStream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        eventStream = nil
    }
}
