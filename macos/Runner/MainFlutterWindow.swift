import Cocoa
import FlutterMacOS
import Security

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.minSize = NSSize(width: 360, height: 560)

    RegisterGeneratedPlugins(registry: flutterViewController)
    KeyVault.register(with: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}

/// Keeps one secret in this device's Keychain, never in the app's own files.
enum KeyVault {
  private static let item: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword,
    kSecAttrService as String: "com.ashu.ashuos.planner",
    kSecAttrAccount as String: "key",
  ]

  static func register(with messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "ashuos/key_vault", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "read": read(result)
        case "save": save(call.arguments as? String, result)
        case "remove": finish(SecItemDelete(item as CFDictionary), result)
        default: result(FlutterMethodNotImplemented)
        }
      }
  }

  private static func read(_ result: FlutterResult) {
    var query = item
    query[kSecReturnData as String] = true
    var found: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &found)
    if status == errSecSuccess, let data = found as? Data {
      result(String(data: data, encoding: .utf8))
    } else {
      finish(status, result)
    }
  }

  private static func save(_ key: String?, _ result: FlutterResult) {
    guard let data = key?.data(using: .utf8), !data.isEmpty else {
      return finish(errSecParam, result)
    }
    SecItemDelete(item as CFDictionary)
    var new = item
    new[kSecValueData as String] = data
    new[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    finish(SecItemAdd(new as CFDictionary, nil), result)
  }

  private static func finish(_ status: OSStatus, _ result: FlutterResult) {
    if status == errSecSuccess || status == errSecItemNotFound {
      result(nil)
    } else {
      result(FlutterError(code: "keychain", message: "Status \(status)", details: nil))
    }
  }
}
