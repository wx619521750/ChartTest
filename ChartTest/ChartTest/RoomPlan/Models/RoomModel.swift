//
//  RoomModel.swift
//  WifiMesh
//
//  Created by 王星鑫 on 2023/1/11.
//

import UIKit

//MARK: ====房间名的枚举====
enum RoomType:String,Codable{
    case livingRoom = "Living room"
    case diningRoom = "Dining room"
    case Kitchen = "Kitchen"
    case mainBedroom = "Main bedroom"
    case spareBedroom = "Spare bedroom"
    case Bathroom = "Bathroom"
    case Balcony = "Balcony"
    case Hallway = "Hallway"
}

//MARK: ====房间模型====
class RoomModel:Codable,Copyable,Equatable{
    
    weak var floorModel:FloorModel?
    
    //实现equatable协议 用来盘电压表两个房间是否是同一个房间
    static func == (lhs: RoomModel, rhs: RoomModel) -> Bool {
        lhs.roomElements == rhs.roomElements
    }
    
    /// 点击区域内外边距
    static let roomElementEdge:CGFloat = 22
    //吸附效果的距离
    static let elementAdsorbDistance:CGFloat = 5
    
    ///是否是编辑状态
    var isEditing = false{
        didSet{
            for element in self.roomElements{
                element.isEditing = isEditing
                if !isEditing{
                    element.dragingPoint = nil
                }
            }
        }
    }
    
    /// 房间元素列表
    var roomElements:[RoomElement]
    //    房间类型
    var roomType:RoomType = .livingRoom
    
    
    /// 测试的信号值
    var testRssi:CGFloat?
    
    /// 测试的时候链接的router的mac
    var rssiMac:String = ""
    
    /// 房间初始化方法
    /// - Parameter origin: 初始位置
    init(origin:CGPoint){
        self.roomElements = [
            RoomElement.init(startPoint: .init(x: -50+origin.x, y: -50+origin.y), endPoint: .init(x: 50+origin.x, y: -50+origin.y), direction: .top, type: .wall),
            RoomElement.init(startPoint: .init(x: 50+origin.x, y: -50+origin.y), endPoint: .init(x: 50+origin.x, y: 50+origin.y), direction: .right, type: .wall),
            RoomElement.init(startPoint: .init(x: 50+origin.x, y: 50+origin.y), endPoint: .init(x: -50+origin.x, y: 50+origin.y), direction: .bottom, type: .wall),
            RoomElement.init(startPoint: .init(x: -50+origin.x, y: 50+origin.y), endPoint: .init(x: -50+origin.x, y: -50+origin.y), direction: .left, type: .wall),
            
        ]
        self.updateList()
    }
    
    
    /// 需要序列化的属性
    enum CodingKeys: CodingKey {
        case roomElements
        case roomType
        case testRssi
        case rssiMac
    }
    //    实现codable协议
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.roomElements, forKey: .roomElements)
        try container.encode(self.roomType.rawValue, forKey: .roomType)
        try container.encode(self.testRssi, forKey: .testRssi)
        try container.encode(self.rssiMac, forKey: .rssiMac)
    }
    
    /// 实现codable协议
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.roomElements = try container.decode([RoomElement].self, forKey: .roomElements)
        self.roomType = try container.decode(RoomType.self, forKey: .roomType)
        self.testRssi = try container.decodeIfPresent(CGFloat.self, forKey: .testRssi)
        self.rssiMac = try container.decodeIfPresent(String.self, forKey: .rssiMac) ?? ""
        self.updateList()
    }
    
    /// 通过房间列表组织数据
    func updateList(){
        // 数组保存轮廓顺序，不能通过重合坐标重新推断连接关系。
        guard !roomElements.isEmpty else{return}
        for (index, element) in roomElements.enumerated(){
            element.preElement = roomElements[(index + roomElements.count - 1) % roomElements.count]
            element.nextElement = roomElements[(index + 1) % roomElements.count]
        }
    }

    /// 获取房间的最大最小xy
    /// - Returns: 最大最小xy元组
    func getMinMaxXY()->(CGFloat,CGFloat,CGFloat,CGFloat){
        var minX:CGFloat = 10000
        var minY:CGFloat = 10000
        var maxX:CGFloat = -10000
        var maxY:CGFloat = -10000
        for element in self.roomElements{
            minX = element.startPoint.x<minX ? element.startPoint.x:minX
            minX = element.endPoint.x<minX ? element.endPoint.x:minX
            minY = element.startPoint.y<minY ? element.startPoint.y:minY
            minY = element.endPoint.y<minY ? element.endPoint.y:minY
            maxX = element.startPoint.x>maxX ? element.startPoint.x:maxX
            maxX = element.endPoint.x>maxX ? element.endPoint.x:maxX
            maxY = element.startPoint.y>maxY ? element.startPoint.y:maxY
            maxY = element.endPoint.y>maxY ? element.endPoint.y:maxY
        }
        return (minX,minY,maxX,maxY)
    }
    
    func clearDragingStatus(){
        self.roomElements.forEach({
            $0.dragingAnchor = .none
            $0.dragingPoint = nil
            $0.dragingBeginDirection = nil
            $0.dragingBeginEndPoint = .zero
            $0.dragingBeginStartPoint = .zero
        })
    }
    
    func updateDragingStatus(touchPoint:CGPoint){
        clearDragingStatus()
        for element in roomElements{
            element.dragingBeginDirection = element.direction
            element.dragingBeginStartPoint = element.startPoint
            element.dragingBeginEndPoint = element.endPoint
        }
        // 优先命中上层墙；命中顶点时，同时选择轮廓中连接该顶点的另一条墙。
        for element in roomElements.reversed(){
            let startDistance = GeometryTool.getDistance(pointStart: touchPoint, pointEnd: element.startPoint)
            let endDistance = GeometryTool.getDistance(pointStart: touchPoint, pointEnd: element.endPoint)
            let anchor:RoomElementDragAnchor
            if min(startDistance, endDistance) <= RoomModel.roomElementEdge{
                anchor = startDistance <= endDistance ? .start : .end
            }else if GeometryTool.pointInRegion(point: touchPoint, region: getElementDragPoints(element: element)){
                anchor = .center
            }else{
                continue
            }
            element.dragingAnchor = anchor
            element.dragingBeginStartPoint = element.startPoint
            element.dragingBeginEndPoint = element.endPoint
            let neighbor:RoomElement?
            switch anchor{
            case .start: neighbor = getPreviousElement(from: element)
            case .end: neighbor = getNextElement(from: element)
            case .center,.none: neighbor = nil
            }
            if let neighbor = neighbor,neighbor !== element{
                let sharesVertex = anchor == .start
                    ? neighbor.endPoint == element.startPoint
                    : neighbor.startPoint == element.endPoint
                if sharesVertex{
                    neighbor.dragingAnchor = anchor == .start ? .end : .start
                    neighbor.dragingBeginStartPoint = neighbor.startPoint
                    neighbor.dragingBeginEndPoint = neighbor.endPoint
                }
            }
            break
        }
    }

    func updateElementDragingPoint(touchPoint:CGPoint){
        
        roomElements.forEach({
            
            
            if $0.dragingAnchor != .none{
                switch $0.direction.axis{
                case .horizontal:
                    $0.dragingPoint = .init(x: touchPoint.x, y: $0.startPoint.y)
                case .vertical:
                    $0.dragingPoint = .init(x: $0.startPoint.x, y: touchPoint.y)
                }
            }
            
        })
    }
    
    func getDragingElement()->[RoomElement]{
        return self.roomElements.filter({$0.dragingAnchor != .none})
    }
    
    //    获取房间名字显示位置
    func getRoomNamePoint(is3D:Bool = false)->CGPoint{
        var lastElement:RoomElement?
        let (minX,minY,_,_) = self.getMinMaxXY()
        var point = CGPoint.init(x: minX, y: minY)
        for element in self.roomElements{
            if element.direction.axis == .horizontal,element.startPoint.y > point.y{
                if is3D{
                    point.x = min(max(element.startPoint.x,element.outerStartPoint.x)+5, max(element.endPoint.x,element.outerEndPoint.x)+5)
                }else{
                    point.x = min(element.startPoint.x+5, element.endPoint.x+5)
                }
                point.y = element.startPoint.y - 15
                lastElement = element
            }
        }
        if is3D{
            point.y = min(lastElement?.startPoint.y ?? minY,lastElement?.outerStartPoint.y ?? minY) - 15
        }
        return point
    }
    
    //    获取测试人位置
    func getTestPeopleRect()->CGRect{
        let (minX,minY,maxX,maxY) = self.getMinMaxXY()
        let center = CGPoint.init(x: (minX + maxX) * 0.5, y: (minY + maxY) * 0.5)
        return CGRect.init(x: center.x - 10, y: center.y - 15, width: 20, height: 30)
    }
    
    
    
    ///获取当前元素前一个
    func getPreviousElement(from element:RoomElement)->RoomElement?{
        guard let index = roomElements.firstIndex(where: { $0 === element }) else{return nil}
        return roomElements[(index + roomElements.count - 1) % roomElements.count]
    }
    //获取当前元素后一个
    func getNextElement(from element:RoomElement)->RoomElement?{
        guard let index = roomElements.firstIndex(where: { $0 === element }) else{return nil}
        return roomElements[(index + 1) % roomElements.count]
    }

    /// 获取room的所有顶点
    func getPointsFromElement() -> [CGPoint]{
        return roomElements.map { element in
            element.startPoint
        }
    }
    
    /// 获取room的内部点击区域所有顶点
    func getInnerPointsFromElement() -> [CGPoint]{
        var points = [CGPoint]()
        for element in self.roomElements{
            guard let preElement = self.getPreviousElement(from: element) else{return points}
            var point = CGPoint.zero
            switch element.direction{
            case .top:
                point.y = element.startPoint.y + RoomModel.roomElementEdge
                point.x = element.startPoint.x
                setPoint(point: &point, preElement: preElement)
            case .bottom:
                point.y = element.startPoint.y - RoomModel.roomElementEdge
                point.x = element.startPoint.x
                setPoint(point: &point, preElement: preElement)
            case .left:
                point.x = element.startPoint.x + RoomModel.roomElementEdge
                point.y = element.startPoint.y
                setPoint(point: &point, preElement: preElement)
            case .right:
                point.x = element.startPoint.x - RoomModel.roomElementEdge
                point.y = element.startPoint.y
                setPoint(point: &point, preElement: preElement)
            }
            points.append(point)
        }
        return points
        func setPoint(point:inout CGPoint,preElement:RoomElement){
            switch preElement.direction{
            case .top:
                point.y = preElement.startPoint.y + RoomModel.roomElementEdge
            case .bottom:
                point.y = preElement.startPoint.y - RoomModel.roomElementEdge
            case .left:
                point.x = preElement.startPoint.x + RoomModel.roomElementEdge
            case .right:
                point.x = preElement.startPoint.x - RoomModel.roomElementEdge
            }
        }
    }
    
    /// 获取room的内部点击区域所有顶点
    func getOuterPointsFromElement() -> [CGPoint]{
        var points = [CGPoint]()
        for element in self.roomElements{
            guard let preElement = self.getPreviousElement(from: element) else{return points}
            var point = CGPoint.zero
            switch element.direction{
            case .top:
                point.y = element.startPoint.y - RoomModel.roomElementEdge
                point.x = element.startPoint.x
                setPoint(point: &point, preElement: preElement)
            case .bottom:
                point.y = element.startPoint.y + RoomModel.roomElementEdge
                point.x = element.startPoint.x
                setPoint(point: &point, preElement: preElement)
            case .left:
                point.x = element.startPoint.x - RoomModel.roomElementEdge
                point.y = element.startPoint.y
                setPoint(point: &point, preElement: preElement)
            case .right:
                point.x = element.startPoint.x + RoomModel.roomElementEdge
                point.y = element.startPoint.y
                setPoint(point: &point, preElement: preElement)
            }
            points.append(point)
        }
        return points
        
        func setPoint(point:inout CGPoint,preElement:RoomElement){
            switch preElement.direction{
            case .top:
                point.y = preElement.startPoint.y - RoomModel.roomElementEdge
            case .bottom:
                point.y = preElement.startPoint.y + RoomModel.roomElementEdge
            case .left:
                point.x = preElement.startPoint.x - RoomModel.roomElementEdge
            case .right:
                point.x = preElement.startPoint.x + RoomModel.roomElementEdge
            }
        }
        
    }
    
    //根据element获取element的拖拽区域
    func getElementDragPoints(element:RoomElement) -> [CGPoint]{
        var points = [CGPoint]()
        let index = self.roomElements.firstIndex { ele in
            ele === element
        }
        guard let index = index else{return points}
        var startOuterPoint = CGPoint.zero
        var startInnerPoint = CGPoint.zero
        var endOuterPoint = CGPoint.zero
        var endInnerPoint = CGPoint.zero
        let outerPoints = self.getOuterPointsFromElement()
        let innerPoints = self.getInnerPointsFromElement()
        if outerPoints.count != roomElements.count || innerPoints.count != roomElements.count {
            return points
        }
        startOuterPoint = outerPoints[index]
        startInnerPoint = innerPoints[index]
        let nextIndex = (index + 1)%outerPoints.count
        endOuterPoint = outerPoints[nextIndex]
        endInnerPoint = innerPoints[nextIndex]
        points.append(startOuterPoint)
        points.append(startInnerPoint)
        points.append(endInnerPoint)
        points.append(endOuterPoint)
        return points
    }
    
    
    /// 更新roomelement 并处理吸附效果
    /// - Parameters:
    ///   - roomModelBefore: 更新前的房间模型
    ///   - beginPoint: 手势开始点
    ///   - movingPoint: 手势当前移动的点
    ///   - otherRooms: 其他房间列表
    func updateRoomFrame(roomModelBefore: RoomModel,beginPoint:CGPoint, movingPoint: CGPoint,otherRooms:[RoomModel]){
        let offsetX = movingPoint.x - beginPoint.x
        let offsetY = movingPoint.y - beginPoint.y
        for (index,element) in roomElements.enumerated() {
            element.startPoint.x = roomModelBefore.roomElements[index].startPoint.x + offsetX
            element.startPoint.y = roomModelBefore.roomElements[index].startPoint.y + offsetY
            element.endPoint.x = roomModelBefore.roomElements[index].endPoint.x + offsetX
            element.endPoint.y = roomModelBefore.roomElements[index].endPoint.y + offsetY
        }
        
        var autoOffsetX:CGFloat = 100
        var autoOffsetY:CGFloat = 100
        for element in self.roomElements{
            for room in otherRooms {
                for otherElement in room.roomElements{
                    if element.direction.axis == otherElement.direction.axis,element.direction.axis == .horizontal{
                        let offset = otherElement.startPoint.y - element.startPoint.y
                        autoOffsetY = abs(offset) < abs(autoOffsetY) ? offset:autoOffsetY
                    }
                    if element.direction.axis == otherElement.direction.axis,element.direction.axis == .vertical{
                        let offset = otherElement.startPoint.x - element.startPoint.x
                        autoOffsetX = abs(offset) < abs(autoOffsetX) ? offset:autoOffsetX
                    }
                }
            }
        }
        print("autoOffsetX = \(autoOffsetX)")
        print("autoOffsetY = \(autoOffsetY)")
        
        for element in roomElements {
            element.startPoint.x = element.startPoint.x + ((abs(autoOffsetX) > RoomModel.elementAdsorbDistance) ? 0:autoOffsetX)
            element.startPoint.y = element.startPoint.y + ((abs(autoOffsetY) > RoomModel.elementAdsorbDistance) ? 0:autoOffsetY)
            element.endPoint.x = element.endPoint.x + ((abs(autoOffsetX) > RoomModel.elementAdsorbDistance) ? 0:autoOffsetX)
            element.endPoint.y = element.endPoint.y  + ((abs(autoOffsetY) > RoomModel.elementAdsorbDistance) ? 0:autoOffsetY)
        }
        
    }
    
    // 一次手势共用同一组吸附偏移，避免共享顶点的两条墙分别吸附后断开。
    func updateElement(beginPoint:CGPoint,movingPoint:CGPoint){
        let draggingElements = getDragingElement()
        guard !draggingElements.isEmpty else{return}
        let offset = CGPoint(x: movingPoint.x - beginPoint.x, y: movingPoint.y - beginPoint.y)
        applyDragOffset(offset, to: draggingElements)

        let draggingIDs = Set(draggingElements.map { ObjectIdentifier($0) })
        let targets = (floorModel?.rooms ?? []).flatMap { $0.roomElements }.filter {
            !draggingIDs.contains(ObjectIdentifier($0)) && $0.startPoint != $0.endPoint
        }
        let vertexElement = draggingElements.first {
            $0.dragingAnchor == .start || $0.dragingAnchor == .end
        }
        let reference = vertexElement ?? draggingElements[0]
        let point = reference.dragingAnchor == .end ? reference.endPoint : reference.startPoint
        let axis = (reference.dragingBeginDirection ?? reference.direction).axis
        var snapX:CGFloat?
        var snapY:CGFloat?
        for target in targets{
            // 保留沿墙延长线对齐的行为；墙身拖动只允许沿法线吸附。
            if target.direction.axis == .vertical,vertexElement != nil || axis == .vertical{
                let delta = target.startPoint.x - point.x
                if abs(delta) <= RoomModel.elementAdsorbDistance,
                   abs(delta) < abs(snapX ?? .infinity){
                    snapX = delta
                }
            }
            if target.direction.axis == .horizontal,vertexElement != nil || axis == .horizontal{
                let delta = target.startPoint.y - point.y
                if abs(delta) <= RoomModel.elementAdsorbDistance,
                   abs(delta) < abs(snapY ?? .infinity){
                    snapY = delta
                }
            }
        }
        // 重新从手势起点计算，保证两条墙共享相同顶点，且吸附不会逐帧累积。
        var finalOffset = CGPoint(x: offset.x + (snapX ?? 0), y: offset.y + (snapY ?? 0))
        applyDragOffset(finalOffset, to: draggingElements)
        udpateRoomElementAfterMoved()
        // 用同一组手势偏移收拢短墙，保证共享顶点和相邻墙仍然连接。
        for _ in 0..<roomElements.count{
            let collapse = shortWallCollapseOffset()
            guard collapse != .zero else{break}
            finalOffset.x += collapse.x
            finalOffset.y += collapse.y
            applyDragOffset(finalOffset, to: draggingElements)
            udpateRoomElementAfterMoved()
        }
    }

    private func shortWallCollapseOffset()->CGPoint{
        var offsetX:CGFloat?
        var offsetY:CGFloat?
        for element in roomElements{
            guard let direction = element.dragingBeginDirection else{continue}
            let horizontal = direction.axis == .horizontal
            let start = horizontal ? element.startPoint.x : element.startPoint.y
            let end = horizontal ? element.endPoint.x : element.endPoint.y
            let beginStart = horizontal ? element.dragingBeginStartPoint.x : element.dragingBeginStartPoint.y
            let beginEnd = horizontal ? element.dragingBeginEndPoint.x : element.dragingBeginEndPoint.y
            let length = abs(end - start)
            guard length > 0,length <= RoomModel.elementAdsorbDistance,
                  length < abs(beginEnd - beginStart) else{continue}
            let delta:CGFloat
            if start != beginStart,end == beginEnd{
                delta = end - start
            }else if end != beginEnd,start == beginStart{
                delta = start - end
            }else{
                continue
            }
            if horizontal{
                if abs(delta) < abs(offsetX ?? .infinity){offsetX = delta}
            }else{
                if abs(delta) < abs(offsetY ?? .infinity){offsetY = delta}
            }
        }
        return CGPoint(x: offsetX ?? 0, y: offsetY ?? 0)
    }

    private func applyDragOffset(_ offset:CGPoint,to elements:[RoomElement]){
        for element in elements{
            element.startPoint = element.dragingBeginStartPoint
            element.endPoint = element.dragingBeginEndPoint
            let axis = (element.dragingBeginDirection ?? element.direction).axis
            switch element.dragingAnchor{
            case .start:
                element.startPoint.x += offset.x
                element.startPoint.y += offset.y
                if axis == .horizontal{
                    element.endPoint.y += offset.y
                }else{
                    element.endPoint.x += offset.x
                }
            case .end:
                element.endPoint.x += offset.x
                element.endPoint.y += offset.y
                if axis == .horizontal{
                    element.startPoint.y += offset.y
                }else{
                    element.startPoint.x += offset.x
                }
            case .center:
                if axis == .horizontal{
                    element.startPoint.y += offset.y
                    element.endPoint.y += offset.y
                }else{
                    element.startPoint.x += offset.x
                    element.endPoint.x += offset.x
                }
            case .none: break
            }
        }
    }

    //分割元素
    func divideElement(devidePoint:CGPoint,element:RoomElement){
        guard let index = roomElements.firstIndex(where: { $0 === element }) else{return}
        let newElement = RoomElement.init(startPoint: devidePoint, endPoint: element.endPoint, direction: element.direction, type: element.type)
        element.endPoint = devidePoint
        self.roomElements.insert(newElement, at: index + 1)
        self.updateList()
    }
    
    
    /// 手势结束后清理退化墙段；拖动中保留它们，以便越过重合点后继续拖动。
    func removeZeroLengthElements(){
        let removed = roomElements.filter { $0.startPoint == $0.endPoint }
        guard !removed.isEmpty else{return}
        roomElements.removeAll { $0.startPoint == $0.endPoint }
        for element in removed{
            element.preElement = nil
            element.nextElement = nil
            element.dragingAnchor = .none
            element.dragingPoint = nil
            element.dragingBeginDirection = nil
        }
        updateList()
    }

    func udpateRoomElementAfterMoved(){
        for element in roomElements {
            
            switch element.dragingAnchor{
                
            case .start,.end,.center:
                updatePreNextElemnt(element: element)
                continue
            case .none:continue
            }
        }
        
        updateList()
        
    }
    
    
    /// 通过当前元素位置更新首尾的元素坐标
    /// - Parameter element: 当前元素
    func updatePreNextElemnt(element:RoomElement){
        guard let preElement = element.preElement,let nextElement = element.nextElement else{return}
        let axis = (element.dragingBeginDirection ?? element.direction).axis
        let previousAxis = (preElement.dragingBeginDirection ?? preElement.direction).axis
        let nextAxis = (nextElement.dragingBeginDirection ?? nextElement.direction).axis

        if axis != previousAxis{
            alignConnectedElements(from: element, backwards: true)
        }else{
            if axis == .horizontal{
                preElement.endPoint.x = element.startPoint.x
            }else{
                preElement.endPoint.y = element.startPoint.y
            }
            if preElement.endPoint != element.startPoint,
               let index = roomElements.firstIndex(where: { $0 === element }){
                let connector = RoomElement(startPoint: preElement.endPoint, endPoint: element.startPoint)
                connector.dragingBeginDirection = connector.direction
                connector.dragingBeginStartPoint = connector.startPoint
                connector.dragingBeginEndPoint = connector.endPoint
                roomElements.insert(connector, at: index)
            }
        }
        if axis != nextAxis{
            alignConnectedElements(from: element, backwards: false)
        }else{
            if axis == .horizontal{
                nextElement.startPoint.x = element.endPoint.x
            }else{
                nextElement.startPoint.y = element.endPoint.y
            }
            if element.endPoint != nextElement.startPoint,
               let index = roomElements.firstIndex(where: { $0 === element }){
                let connector = RoomElement(startPoint: element.endPoint, endPoint: nextElement.startPoint)
                connector.dragingBeginDirection = connector.direction
                connector.dragingBeginStartPoint = connector.startPoint
                connector.dragingBeginEndPoint = connector.endPoint
                roomElements.insert(connector, at: index + 1)
            }
        }
        // 拖动中保留缩到零长度的相邻墙，允许手指越过或返回原顶点。
    }

    /// 传播顶点变化，同时保持相邻墙的原轴向，避免生成斜墙。
    private func alignConnectedElements(from element:RoomElement, backwards:Bool){
        var current = element
        var target = backwards ? element.startPoint : element.endPoint
        for _ in 0..<max(roomElements.count - 1, 0){
            guard let neighbor = backwards ? current.preElement : current.nextElement,
                  neighbor !== element else{break}
            let axis = (neighbor.dragingBeginDirection ?? neighbor.direction).axis
            let oldFarPoint = backwards ? neighbor.startPoint : neighbor.endPoint
            var farPoint = oldFarPoint
            if axis == .horizontal{
                farPoint.y = target.y
            }else{
                farPoint.x = target.x
            }
            if backwards{
                neighbor.endPoint = target
                neighbor.startPoint = farPoint
            }else{
                neighbor.startPoint = target
                neighbor.endPoint = farPoint
            }
            if farPoint == oldFarPoint{break}
            target = farPoint
            current = neighbor
        }
    }

}
