//
//  SystemMonitor.swift
//  system_monitor
//
//  Created by luke zhang on 2026/1/5.
//

import Foundation
import Darwin

class SystemMonitor {
    static let shared = SystemMonitor()

    // MARK: - 状态缓存 (用于计算差值)
    private var prevUser: Double = 0
    private var prevSystem: Double = 0
    private var prevNice: Double = 0
    private var prevIdle: Double = 0

    // --- 1. 获取 CPU 瞬时使用率 (0.0 - 1.0) ---
    func getCPUUsage() -> Double {
        var cpuCount = mach_msg_type_number_t(0)
        var infoCount = mach_msg_type_number_t(0)
        var info = processor_info_array_t(bitPattern: 0)
        let host = mach_host_self()
        
        let result = host_processor_info(host, PROCESSOR_CPU_LOAD_INFO, &cpuCount, &info, &infoCount)
        guard result == KERN_SUCCESS, let infoArray = info else { return 0.0 }
        
        // 1. 累加当前所有核心的数据
        var currentUser: Double = 0
        var currentSystem: Double = 0
        var currentNice: Double = 0
        var currentIdle: Double = 0
        
        let numCPUs = Int(cpuCount)
        for i in 0..<numCPUs {
            let base = i * Int(CPU_STATE_MAX)
            if base + Int(CPU_STATE_IDLE) < Int(infoCount) {
                currentUser += Double(infoArray[base + Int(CPU_STATE_USER)])
                currentSystem += Double(infoArray[base + Int(CPU_STATE_SYSTEM)])
                currentNice += Double(infoArray[base + Int(CPU_STATE_NICE)])
                currentIdle += Double(infoArray[base + Int(CPU_STATE_IDLE)])
            }
        }
        
        // 2. 释放内存
        let infoSize = Int(infoCount) * MemoryLayout<integer_t>.stride
        vm_deallocate(mach_task_self_, vm_address_t(bitPattern: infoArray), vm_size_t(infoSize))
        
        // 3. 计算差值 (Delta) = 当前 - 上次
        let deltaUser = currentUser - prevUser
        let deltaSystem = currentSystem - prevSystem
        let deltaNice = currentNice - prevNice
        let deltaIdle = currentIdle - prevIdle
        
        // 4. 更新缓存，供下一次计算使用
        prevUser = currentUser
        prevSystem = currentSystem
        prevNice = currentNice
        prevIdle = currentIdle
        
        // 5. 计算百分比
        let total = deltaUser + deltaSystem + deltaNice + deltaIdle
        let used = deltaUser + deltaSystem + deltaNice
        
        // 第一次运行时，prev 都是 0，会导致算出来是平均值（或者如果不想要第一次的平均值，可以返回 0）
        // 这里 total > 0 防止除以零崩溃
        if total > 0 {
            return used / total
        } else {
            return 0.0
        }
    }
    
    // --- 2. 获取内存使用率 (适配 M1/M2/M3) ---
    func getMemoryUsage() -> (used: Double, total: Double) {
        var stats = vm_statistics64()
        var size = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let host = mach_host_self()

        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &size)
            }
        }

        guard result == KERN_SUCCESS else { return (0, 0) }

        // vm_kernel_page_size 会自动获取当前系统的页大小
        let pageSize = Double(vm_kernel_page_size)

        let active = Double(stats.active_count) * pageSize
        let wired = Double(stats.wire_count) * pageSize
        let compressed = Double(stats.compressor_page_count) * pageSize

        let used = active + wired + compressed
        let total = Double(ProcessInfo.processInfo.physicalMemory)

        return (used, total)
    }
}
