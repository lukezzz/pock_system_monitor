//
//  Preferences.swift
//  system_monitor
//
//  Created by luke zhang on 2026/1/5.
//

import Foundation

// 定义通知名称
extension Notification.Name {
    static let didChangeRefreshInterval = Notification.Name("didChangeRefreshInterval")
    //样式改变通知
    static let didChangeWidgetStyle = Notification.Name("didChangeWidgetStyle")
}

// 定义显示样式枚举
enum WidgetStyle: String, CaseIterable {
    case text
    case graph
}

struct Preferences {
    // 定义所有的 Key
    internal enum Keys: String {
        case refreshInterval
        case widgetStyle
    }
    
    // 下标访问方法
    static subscript<T>(_ key: Keys) -> T {
        get {
            guard let value = UserDefaults.standard.value(forKey: key.rawValue) as? T else {
                // 默认值逻辑
                switch key {
                case .refreshInterval:
                    return 5.0 as! T // 默认 5秒
                case .widgetStyle:
                    return "text" as! T // 默认显示文本
                }
            }
            return value
        }
        set {
            UserDefaults.standard.setValue(newValue, forKey: key.rawValue)
        }
    }
    
    // 重置方法 (Pock 可能会调用)
    static func reset() {
        Preferences[.refreshInterval] = 5.0
        Preferences[.widgetStyle] = WidgetStyle.text.rawValue
    }
}
