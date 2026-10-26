//
//  RoomElement.swift
//  WifiMesh
//
//  Created by 王星鑫 on 2023/1/11.
//

import UIKit


//MARK: ====房间元素模型====

enum RoomElementDragAnchor{
    case start
    case end
    case center
    case none
}

class RoomElement:Equatable,Codable,Copyable{
    
    //    元素开始点坐标
    var startPoint:CGPoint
    //    元素结束点坐标
    var endPoint:CGPoint
    //    元素方向
    var direction:RoomElementDirection{
        if startPoint.x == endPoint.x {
            return endPoint.y >= startPoint.y ? .right : .left
        }
        return endPoint.x >= startPoint.x ? .top : .bottom
    }
    //    元素类型
    var type:RoomElementType = .wall
    //    手势在元素中的位置
    var dragingPoint:CGPoint?
    //    元素的编辑状态
    var isEditing = false
    
    //用于保存开始拖动的初始坐标
    var dragingBeginStartPoint:CGPoint = .zero
    var dragingBeginEndPoint:CGPoint = .zero
    var dragingAnchor:RoomElementDragAnchor = .none
    var dragingBeginDirection:RoomElementDirection?
    
    /// 热力图3D效果开始点坐标
    var outerStartPoint:CGPoint{
        let offsetx:CGFloat = startPoint.x >= 0 ?5:-5
        let offsety:CGFloat = startPoint.y >= 0 ?5:-5
        return .init(x: (self.startPoint.x+offsetx)*1.01, y: (self.startPoint.y+offsety)*1.01)
    }
    /// 热力图3D效果结束点坐标
    var outerEndPoint:CGPoint{
        let offsetx:CGFloat = endPoint.x >= 0 ?5:-5
        let offsety:CGFloat = endPoint.y >= 0 ?5:-5
        return .init(x: (self.endPoint.x+offsetx)*1.01, y: (self.endPoint.y+offsety)*1.01)
    }
    
    //    需要序列化的属性
    enum CodingKeys: CodingKey {
        case startX
        case startY
        case stopX
        case stopY
        case type
    }
    //    序列化为json
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        let startX = try container.decode(CGFloat.self, forKey: .startX)
        let startY = try container.decode(CGFloat.self, forKey: .startY)
        
        let stopX = try container.decode(CGFloat.self, forKey: .stopX)
        let stopY = try container.decode(CGFloat.self, forKey: .stopY)
        self.startPoint = CGPoint.init(x: startX, y: startY)
        self.endPoint = CGPoint.init(x: stopX, y: stopY)
        self.type = try container.decode(RoomElementType.self, forKey: .type)
    }
    //    序列化为json
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.startPoint.x, forKey: .startX)
        try container.encode(self.startPoint.y, forKey: .startY)
        
        try container.encode(self.endPoint.x, forKey: .stopX)
        try container.encode(self.endPoint.y, forKey: .stopY)
        
        try container.encode(self.type, forKey: .type)
    }
    
    /// 当前元素前一个元素
    var preElement:RoomElement?
    
    /// 当前元素后一个元素
    var nextElement:RoomElement?
    
    /// 元素的长度
    var elementLength:CGFloat{
        switch self.direction{
        case .top,.bottom: return abs(endPoint.x-startPoint.x)
        case .left,.right:return abs(endPoint.y-startPoint.y)
        }
    }
    
    //    元素初始化方法
    init(startPoint: CGPoint, endPoint: CGPoint, direction: RoomElementDirection, type: RoomElementType) {
        self.startPoint = startPoint
        self.endPoint = endPoint
        self.type = type
    }
    
    init(startPoint: CGPoint, endPoint: CGPoint) {
        self.startPoint = startPoint
        self.endPoint = endPoint
    }
    
    //    实现equalble协议
    static func == (lhs: RoomElement, rhs: RoomElement) -> Bool {
        lhs.startPoint == rhs.startPoint&&lhs.endPoint == rhs.endPoint&&lhs.direction == rhs.direction&&lhs.type == rhs.type
    }
    
    
    /// 编辑状态下小三角形的坐标列表
    var arrow1Points:[CGPoint]{
        switch self.direction{
        case .top,.bottom:
            let firstPoint = CGPoint.init(x: (startPoint.x + endPoint.x)*0.5 - 11, y: endPoint.y + 3)
            let secondPoint = CGPoint.init(x: (startPoint.x + endPoint.x)*0.5 + 11, y: endPoint.y + 3)
            let thirdPoint = CGPoint.init(x: (startPoint.x + endPoint.x)*0.5, y: endPoint.y + 10)
            return [firstPoint,secondPoint,thirdPoint]
        case .left,.right:
            let firstPoint = CGPoint.init(x: startPoint.x - 3, y: (endPoint.y + startPoint.y)*0.5 - 11)
            let secondPoint = CGPoint.init(x: startPoint.x - 3, y: (endPoint.y + startPoint.y)*0.5 + 11)
            let thirdPoint = CGPoint.init(x: startPoint.x - 10, y: (endPoint.y + startPoint.y)*0.5)
            return [firstPoint,secondPoint,thirdPoint]
        }
    }
    
    /// 编辑状态下小三角形的坐标列表
    var arrow2Points:[CGPoint]{
        switch self.direction{
        case .top,.bottom:
            let firstPoint = CGPoint.init(x: (startPoint.x + endPoint.x)*0.5 - 11, y: endPoint.y - 3)
            let secondPoint = CGPoint.init(x: (startPoint.x + endPoint.x)*0.5 + 11, y: endPoint.y - 3)
            let thirdPoint = CGPoint.init(x: (startPoint.x + endPoint.x)*0.5, y: endPoint.y - 10)
            return [firstPoint,secondPoint,thirdPoint]
        case .left,.right:
            let firstPoint = CGPoint.init(x: startPoint.x + 3, y: (endPoint.y + startPoint.y)*0.5 - 11)
            let secondPoint = CGPoint.init(x: startPoint.x + 3, y: (endPoint.y + startPoint.y)*0.5 + 11)
            let thirdPoint = CGPoint.init(x: startPoint.x + 10, y: (endPoint.y + startPoint.y)*0.5)
            return [firstPoint,secondPoint,thirdPoint]
        }
    }
}

//MARK: ====房间元素类型====
enum RoomElementType:Int,Equatable,Codable{
    case wall = 1
    case door = 0
    case window = 2
    case empty = 3
}

//MARK: ====房间元素方向====
enum RoomElementDirection:Equatable,Codable{
    case top
    case bottom
    case left
    case right
    var axis:RoomElementDirectionAxis{
        switch self{
        case .left,.right: return .vertical
        case .top,.bottom: return .horizontal
        }
    }
}
//MARK: ====房间元素轴向====
enum RoomElementDirectionAxis:Equatable,Codable{
    case horizontal
    case vertical
}

