import AppKit

/// Every undocumented macOS symbol the app uses, looked up at runtime. If one disappears in a
/// future macOS, the function returns `nil` and callers use a public alternative.
///
/// `KlaviaturaCore` has one more: the input menu label in `InputSource.swift`.
enum PrivateAPI {
    /// The Dock's frame in global coordinates with the origin at the top left.
    static func dockRect() -> CGRect? {
        typealias Function = @convention(c) (UnsafeMutablePointer<CGRect>) -> Void
        guard let function: Function = symbol("CoreDockGetRect") else { return nil }
        var rect = CGRect.zero
        function(&rect)
        return rect.isEmpty ? nil : rect
    }

    static func dockAutoHides() -> Bool? {
        typealias Function = @convention(c) () -> DarwinBoolean
        guard let function: Function = symbol("CoreDockGetAutoHideEnabled") else { return nil }
        return function().boolValue
    }

    /// Whether the active Space belongs to a full-screen app, where the Dock is hidden.
    static func isFullScreenSpaceActive() -> Bool? {
        typealias Connection = @convention(c) () -> Int32
        typealias ActiveSpace = @convention(c) (Int32) -> UInt64
        typealias SpaceType = @convention(c) (Int32, UInt64) -> Int32
        guard let connection: Connection = symbol("CGSMainConnectionID"),
            let activeSpace: ActiveSpace = symbol("CGSGetActiveSpace"),
            let spaceType: SpaceType = symbol("CGSSpaceGetType")
        else { return nil }
        let id = connection()
        let fullScreenType: Int32 = 4
        return spaceType(id, activeSpace(id)) == fullScreenType
    }

    private static func symbol<Function>(_ name: String) -> Function? {
        guard let pointer = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return unsafeBitCast(pointer, to: Function.self)
    }
}
