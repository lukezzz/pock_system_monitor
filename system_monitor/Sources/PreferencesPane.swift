//
//  PreferencesPane.swift
//  system_monitor
//
//  Created by luke zhang on 2026/1/5.
//

import Cocoa
import PockKit

class PreferencesPane: NSViewController, PKWidgetPreference {

    
    // MARK: - PKWidgetPreference Protocol
    // 必须指定 nibName，Pock 会用这个名字去 Bundle 里找 xib
    static var nibName: NSNib.Name = "PreferencesPane"
    
    // MARK: - UI Elements
    @IBOutlet weak var intervalTextField: NSTextField!
    @IBOutlet weak var styleSegmentedControl: NSSegmentedControl!

    
    // 必须实现 reset 方法
    func reset() {
        Preferences.reset()
        updateUI()
        NotificationCenter.default.post(name: .didChangeRefreshInterval, object: nil)
        NotificationCenter.default.post(name: .didChangeWidgetStyle, object: nil)

    }
    
    
   
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 设置代理
        intervalTextField.delegate = self
        
        // 初始化 UI 显示
        updateUI()
    }
    
    private func updateUI() {
        // 1. 更新输入框
        let current: Double = Preferences[.refreshInterval]
        intervalTextField.stringValue = String(format: "%.0f", current)
        
        // 2. 更新分段控制器选中状态
        let styleRaw: String = Preferences[.widgetStyle]
        // 找到对应的索引 (0: text, 1: graph)
        if let style = WidgetStyle(rawValue: styleRaw),
           let index = WidgetStyle.allCases.firstIndex(of: style) {
            styleSegmentedControl.selectedSegment = index
        } else {
            styleSegmentedControl.selectedSegment = 0
        }
    }
    
    // 处理样式切换点击事件
    @IBAction func didChangeStyle(_ sender: NSSegmentedControl) {
        let index = sender.selectedSegment
        // 安全检查
        if index < WidgetStyle.allCases.count {
            let selectedStyle = WidgetStyle.allCases[index]
            
            // 保存并发送通知
            Preferences[.widgetStyle] = selectedStyle.rawValue
            NotificationCenter.default.post(name: .didChangeWidgetStyle, object: nil)
            
            print("[Preferences] Style changed to: \(selectedStyle.rawValue)")
        }
    }
}

// MARK: - NSTextFieldDelegate
extension PreferencesPane: NSTextFieldDelegate {
    func controlTextDidEndEditing(_ obj: Notification) {
        guard let textField = obj.object as? NSTextField else { return }
        
        if let val = Double(textField.stringValue), val >= 1.0 {
            Preferences[.refreshInterval] = val
            NotificationCenter.default.post(name: .didChangeRefreshInterval, object: nil)
        } else {
            updateUI()
        }
    }
}
