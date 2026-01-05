//
//  SystemMonitorWidget.swift
//  system_monitor
//
//  Created by luke zhang on 2026/1/5.
//  
//

import Foundation
import AppKit
import PockKit

class SystemMonitorWidget: PKWidget {
    
    static var identifier: String = "com.wiimeet.system-monitor"
    var customizationLabel: String = "System Monitor"
    var view: NSView!
    
    
    // 文本模式的 UI
    private var textContainer: NSStackView!
    private var cpuLabel: NSTextField!
    private var memLabel: NSTextField!
    
    // 图表模式的 UI
    private var graphContainer: NSStackView!
    private var cpuChart: LineChartView!
    private var memChart: LineChartView!
    
    // 历史数据 (最大保留 50 个点)
    private var cpuHistory: [Double] = Array(repeating: 0.0, count: 50)
    private var memHistory: [Double] = Array(repeating: 0.0, count: 50)
    
    // MARK: - Logic
    private var timer: Timer?
    
    // 必须实现的初始化方法
    required init() {
        self.view = NSView(frame: .zero)
        setupUI()
        
        // 注册通知：监听配置修改
        NotificationCenter.default.addObserver(self, selector: #selector(reloadTimer), name: .didChangeRefreshInterval, object: nil)
        // 监听样式切换
        NotificationCenter.default.addObserver(self, selector: #selector(updateStyle), name: .didChangeWidgetStyle, object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        timer?.invalidate()
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        // 1. 设置 CPU 标签
        cpuLabel = createLabel(text: "CPU: --%")
        // 2. 设置 MEM 标签
        memLabel = createLabel(text: "MEM: --%")
        
        // 3. 创建水平布局容器
        textContainer = NSStackView(views: [cpuLabel, memLabel])
        textContainer.orientation = .horizontal
        textContainer.spacing = 10
        textContainer.distribution = .fillProportionally
        
        // --- 创建图表视图 ---
        // CPU 图表
        cpuChart = LineChartView()
        cpuChart.lineColor = .systemRed // CPU 用红色
        cpuChart.translatesAutoresizingMaskIntoConstraints = false
        cpuChart.widthAnchor.constraint(equalToConstant: 60).isActive = true // 设定宽度
        
        // 内存 图表
        memChart = LineChartView()
        memChart.lineColor = .systemBlue // 内存用蓝色
        memChart.translatesAutoresizingMaskIntoConstraints = false
        memChart.widthAnchor.constraint(equalToConstant: 60).isActive = true
        
        graphContainer = NSStackView(views: [cpuChart, memChart])
        graphContainer.orientation = .horizontal
        graphContainer.spacing = 4 // 图表之间的间距
        graphContainer.edgeInsets = NSEdgeInsets(top: 2, left: 0, bottom: 2, right: 0) // 微调边距
        
        // --- 4 添加到主视图 ---
        view.addSubview(textContainer)
        view.addSubview(graphContainer)
        
        textContainer.translatesAutoresizingMaskIntoConstraints = false
        graphContainer.translatesAutoresizingMaskIntoConstraints = false
               
        
        // 5. 设置约束 (Auto Layout)，让内容撑满 Touch Bar 区域
        for container in [textContainer!, graphContainer!] {
            NSLayoutConstraint.activate([
                container.topAnchor.constraint(equalTo: view.topAnchor),
                container.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                container.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                container.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
        }
        
        // 6. 添加点击事件 (可选，点击刷新)
        let tap = NSClickGestureRecognizer(target: self, action: #selector(updateData))
        view.addGestureRecognizer(tap)
        
        // 初始化显示状态
        updateStyle()
    }
    
    // 辅助方法：快速创建样式统一的标签
    private func createLabel(text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium) // 等宽字体防止数字跳动
        label.textColor = .white
        return label
    }
    
    
    
    // MARK: - Lifecycle
//    func viewDidAppear() {
//        // Widget 显示时启动定时器，1秒刷新一次
//        timer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(updateData), userInfo: nil, repeats: true)
//        timer?.fire() // 立即触发一次
//        print("[SystemMonitor] View appeared")
//    }
//    
//    func viewWillDisappear() {
//        // Widget 隐藏时停止定时器，省电
//        timer?.invalidate()
//        print("[SystemMonitor] View disappeared")
//    }
    func viewDidAppear() {
        startTimer()
    }
        
    func viewWillDisappear() {
        stopTimer()
    }
    
    @objc private func reloadTimer() {
        if view.window != nil { startTimer() }
    }
    
    // 根据设置显示/隐藏对应的 View
    @objc private func updateStyle() {
        let styleRaw: String = Preferences[.widgetStyle]
        let style = WidgetStyle(rawValue: styleRaw) ?? .text
        
        DispatchQueue.main.async {
            switch style {
            case .text:
                self.textContainer.isHidden = false
                self.graphContainer.isHidden = true
            case .graph:
                self.textContainer.isHidden = true
                self.graphContainer.isHidden = false
            }
        }
    }
    
    // 启动定时器逻辑优化
    private func startTimer() {
        stopTimer()
        
        // 从新的 Preferences 获取时间
        let interval: Double = Preferences[.refreshInterval]
        print("[SystemMonitor] Starting timer with interval: \(interval)")
        
        timer = Timer.scheduledTimer(timeInterval: interval,
                                     target: self,
                                     selector: #selector(updateData),
                                     userInfo: nil,
                                     repeats: true)
        timer?.fire()
    }
    
    private func stopTimer() {
           timer?.invalidate()
           timer = nil
       }
    
    // 当收到配置修改通知时，重置定时器
    @objc private func resetTimer() {
        // 只有当 View 正在显示时才重启，否则只是下次 appear 时生效
        if view.window != nil {
            print("Restarting timer with new interval...")
            startTimer()
        }
    }
    
    // MARK: - Update Logic
    @objc private func updateData() {
        // 在后台线程获取数据，避免卡顿 UI
        DispatchQueue.global(qos: .userInitiated).async {
            // 获取最新数据
            let cpuUsage = SystemMonitor.shared.getCPUUsage()
            let memData = SystemMonitor.shared.getMemoryUsage()
            
            // 数据处理
            let cpuVal = cpuUsage
            let memVal = memData.used / memData.total
            
            // 更新历史数据 (移位操作)
            // 移除最老的一个，追加最新的一个
            self.cpuHistory.removeFirst()
            self.cpuHistory.append(cpuVal)
            
            self.memHistory.removeFirst()
            self.memHistory.append(memVal)

            // 回到主线程更新 UI
            DispatchQueue.main.async {
                // 1. 更新文本模式
                self.cpuLabel.stringValue = String(format: "CPU: %d%%", Int(cpuVal * 100))
                self.memLabel.stringValue = String(format: "RAM: %d%%", Int(memVal * 100))
                
                // 2. 更新图表模式
                // 只有当图表显示时才去重绘，节省性能
                if !self.graphContainer.isHidden {
                    self.cpuChart.dataPoints = self.cpuHistory
                    self.memChart.dataPoints = self.memHistory
                    
                    // 简单的动态变色 (如果 CPU 很高，图表变红)
                    self.cpuChart.lineColor = cpuVal > 0.8 ? .systemRed : .systemGreen
                }
            }
        }
    }
}
