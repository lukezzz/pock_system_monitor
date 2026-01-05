//
//  LineChartView.swift
//  system_monitor
//
//  Created by luke zhang on 2026/1/7.
//

import Cocoa

class LineChartView: NSView {
    
    // 数据源：0.0 到 1.0
    var dataPoints: [Double] = [] {
        didSet {
            // 数据更新时请求重绘
            self.needsDisplay = true
        }
    }
    
    // 配置颜色
    var lineColor: NSColor = .systemBlue
    var fillColor: NSColor {
        return lineColor.withAlphaComponent(0.3)
    }
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        guard dataPoints.count > 1 else { return }
        
        // 1. 获取上下文
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        
        let width = self.bounds.width
        let height = self.bounds.height
        let step = width / CGFloat(dataPoints.count - 1)
        
        // 2. 创建路径
        let path = NSBezierPath()
        path.lineWidth = 1.5
        path.lineJoinStyle = .round
        path.lineCapStyle = .round
        
        // 3. 构建线条点
        for (index, value) in dataPoints.enumerated() {
            let x = CGFloat(index) * step
            // y 轴翻转一下，保证 0 在底部 (height * value)
            let y = height * CGFloat(value)
            
            if index == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.line(to: CGPoint(x: x, y: y))
            }
        }
        
        // 4. 绘制填充 (Fill)
        // 复制路径，封闭底部
        let fillPath = path.copy() as! NSBezierPath
        fillPath.line(to: CGPoint(x: width, y: 0)) // 右下角
        fillPath.line(to: CGPoint(x: 0, y: 0))     // 左下角
        fillPath.close()
        
        fillColor.setFill()
        fillPath.fill()
        
        // 5. 绘制折线 (Stroke)
        lineColor.setStroke()
        path.stroke()
        
        // 6. (可选) 绘制边框
        // NSColor.gray.withAlphaComponent(0.2).setStroke()
        // NSBezierPath(rect: bounds).stroke()
    }
}
