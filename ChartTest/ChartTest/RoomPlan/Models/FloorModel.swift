//
//  FloorModel.swift
//  WifiMesh
//
//  Created by 王星鑫 on 2023/1/11.
//

import UIKit
///户型图多个路由点位模型
class RouterPoint:Codable{
    var mac = ""
    var x:Double = 0
    var y:Double = 0
    var name = "Router"
    var isdraging = false
    //    序列化的时候只序列化的属性
    enum CodingKeys: CodingKey {
        case mac
        case x
        case y
        case name
    }
    //获取router显示的范围
    func getRouterRect()->CGRect{
        return .init(x: self.x - 10, y: self.y - 30, width: 20, height: 30)
    }
    
    //获取router显示的范围
    func getRouterRectBig()->CGRect{
        return .init(x: self.x - 30, y: self.y - 30, width: 60, height: 60)
    }
    
    func getRouterRectPoints()->[CGPoint]{
        let rect = self.getRouterRectBig()
        return [.init(x: rect.minX, y: rect.minY),
                .init(x: rect.minX, y: rect.maxY),
                .init(x: rect.maxX, y: rect.maxY),
                .init(x: rect.maxX, y: rect.minY)
        ]
    }
    
    var point:CGPoint{
        return CGPoint.init(x: self.x, y: self.y)
    }
}

/// 楼层模型
class FloorModel:Codable,Copyable {
    //    wifi模型位置
    var routerPoints:[RouterPoint] = []
    //    下一个历史记录
    var nextHistoryFloor:FloorModel?
    //    上一个历史记录
    var preHistoryFloor:FloorModel?
    //    楼层内的房间模型数组
    var rooms:[RoomModel] = []
    //    画布的偏移量
    var offset:CGPoint = .init(x: 0, y: 0)
    //   几种pt点对应实际空间中的距离（单位：米）
    var scales:[CGFloat] = [0.5,0.4,0.3,0.2,0.1,0.09,0.08,0.07,0.06,0.05,0.04,0.03,0.02,0.01]
    //屏幕上一个点对应现实中多少米 默认一个点对应0.05米
    var scale:CGFloat = 0.05{
        didSet{
            self.scaleFloor(oldScale: oldValue, newScale: scale)
        }
    }
    //是否完成测试
    var isFinishTest = false
    
    var mac:String? = ""
    
    //初始化方法
    init(rooms: [RoomModel]) {
        self.rooms = rooms
        self.rooms.forEach({$0.floorModel = self})
    }
    init() {
    }
    
    //    序列化的时候只序列化的属性
    enum CodingKeys: CodingKey {
        case rooms
        case scale
        case routerPoints
        case routerX
        case routerY
        case isFinishTest
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.rooms, forKey: .rooms)
        try container.encode(self.scale, forKey: .scale)
        try container.encode(self.routerPoints, forKey: .routerPoints)
        try container.encode(self.isFinishTest, forKey: .isFinishTest)
    }
//
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.rooms = try container.decode([RoomModel].self, forKey: .rooms)
        self.scale = try container.decode(CGFloat.self, forKey: .scale)
        self.isFinishTest = try container.decodeIfPresent(Bool.self, forKey: .isFinishTest) ?? false
        self.rooms.forEach({$0.floorModel = self})
        guard let routerPoints = try container.decodeIfPresent([RouterPoint].self, forKey: .routerPoints) else{
//            let routerPoint = RouterPoint()
//            routerPoint.x = try container.decode(Double.self, forKey: .routerX)
//            routerPoint.y = try container.decode(Double.self, forKey: .routerY)
//            routerPoint.mac = MeshRouterManager.shared.remoteServerRouter?.mac ?? ""
//            self.routerPoints.append(routerPoint)
            return
        }
        self.routerPoints = routerPoints


    }
    
    
    /// 获取正在编辑的Room
    var editingRoom:RoomModel?{
        get{
            self.rooms.first { room in
                room.isEditing
            }
        }
    }
    
    var hasDragingRoomElement:Bool{
        var has = false
        for room in rooms {
            for element in room.roomElements {
                if element.dragingAnchor != .none{
                    has = true
                }
            }
        }
        return has
    }
    
    func getFirstRoomWithOutRouter()->RoomModel?{
        for room in rooms{
            if let _ = self.routerPoints.first(where: { routerPoint in
                let point = CGPoint(x: routerPoint.x, y: routerPoint.y)
                return !GeometryTool.pointInRegion(point: point, region: room.getPointsFromElement())
            }){
                return room
            }else{
                if self.routerPoints.count == 0{
                    return self.rooms.first
                }
            }
        }
        return nil
    }
    
    /// 或者当前floor的最大最小xy
    /// - Returns: 最大最小xy的元组
    func getMinMaxXY()->(CGFloat,CGFloat,CGFloat,CGFloat){
        var minX:CGFloat = 10000
        var minY:CGFloat = 10000
        var maxX:CGFloat = -10000
        var maxY:CGFloat = -10000
        for room in self.rooms{
            for element in room.roomElements{
                minX = element.startPoint.x<minX ? element.startPoint.x:minX
                minX = element.endPoint.x<minX ? element.endPoint.x:minX
                minY = element.startPoint.y<minY ? element.startPoint.y:minY
                minY = element.endPoint.y<minY ? element.endPoint.y:minY
                maxX = element.startPoint.x>maxX ? element.startPoint.x:maxX
                maxX = element.endPoint.x>maxX ? element.endPoint.x:maxX
                maxY = element.startPoint.y>maxY ? element.startPoint.y:maxY
                maxY = element.endPoint.y>maxY ? element.endPoint.y:maxY
            }
        }
        return (minX,minY,maxX,maxY)
    }
    

    
    
    /// floor坐标转换到画布中心
    func transformToCenterToZero(){
        let (minX,minY,maxX,maxY) = self.getMinMaxXY()
        let centerX = (minX+maxX)*0.5
        let centerY = (minY+maxY)*0.5
        for room in rooms {
            for element in room.roomElements{
                element.startPoint.x -= centerX
                element.startPoint.y -= centerY
                element.endPoint.x -= centerX
                element.endPoint.y -= centerY
            }
        }
        for wifiOriginPoint in self.routerPoints{
            wifiOriginPoint.x -= centerX
            wifiOriginPoint.y -= centerY
        }
    }
    
//    判断时候获取完整的信号测试数据
    func signalTested()->Bool{
        return self.isFinishTest
        //原来是否测试过逻辑
//        var signalTested = true
//        if let _ = self.rooms.first(where: { room in
//            room.testRssi == nil
//        }){
//            signalTested = false
//        }
//        if self.routerPoints.count == 0{
//            signalTested = false
//        }
//        return signalTested
    }
    
//    清空所有信号测试数据
    func clearSigalData(){
        for room in rooms {
            room.testRssi = nil
        }
    }
    
    
    /// floor的缩放
    /// - Parameters:
    ///   - oldScale: 当前的scale
    ///   - newScale: 新的scale
    func scaleFloor(oldScale:CGFloat,newScale:CGFloat){
        for room in rooms {
            for element in room.roomElements{
                element.startPoint.x  *= oldScale/newScale
                element.startPoint.y *= oldScale/newScale
                element.endPoint.x *= oldScale/newScale
                element.endPoint.y *= oldScale/newScale
            }
        }
        for wifiOriginPoint in self.routerPoints{
            wifiOriginPoint.x *= oldScale/newScale
            wifiOriginPoint.y *= oldScale/newScale
        }
    }
    
    /// 在左下方添加一个房间
    func addRoom(){
        var origin = CGPoint.init(x: 0, y: 0)
        if rooms.count != 0{
            let (minX,_,_,maxY) = getMinMaxXY()
            origin.x = minX + 50
            origin.y = maxY + 50
        }
        let newRoom = RoomModel.init(origin: origin)
        rooms.append(newRoom)
        self.rooms.forEach({$0.floorModel = self})
    }
    
    /// 清除所有房间
    func clear(){
        rooms.removeAll()
    }
    
    
    /// 户型图缩小
    func zoomOut(){
        var minDistance:CGFloat = 1000
        var currentIndex = 2
        for (index,value) in scales.enumerated(){
            if minDistance>abs(self.scale - value){
                currentIndex = index
                minDistance = abs(self.scale - value)
            }
        }
        if currentIndex - 1 < 0{
            return
        }
        self.scale = scales[currentIndex - 1]
    }
    //户型图放大
    func zoomIn(){
        var minDistance:CGFloat = 1000
        var currentIndex = 2
        for (index,value) in scales.enumerated(){
            if minDistance>abs(self.scale - value){
                currentIndex = index
                minDistance = abs(self.scale - value)
            }
        }
        if currentIndex + 1  == scales.count{
            return
        }
        self.scale = scales[currentIndex + 1]
    }
    
}
