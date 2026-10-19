//
//  FloorTestSignalDrawer.swift
//  WifiMesh
//
//  Created by 王星鑫 on 2023/1/11.
//

import UIKit

class FloorTestSignalDrawer: NSObject {
    //是否显示小人
    var showPerson = true
    //    floor 模型
    var floorModel:FloorModel?
    //  绘制floor的缩略图
    func drawFrame(ctx:CGContext,room:RoomModel){
        for (_,element) in room.roomElements.enumerated(){
            ctx.move(to: element.startPoint)
            ctx.addLine(to: element.endPoint)
            ctx.setStrokeColor(element.type == .window ? UIColor.systemBlue.cgColor : (element.type == .wall ? UIColor.gray.cgColor:UIColor.clear.cgColor))
            ctx.setLineWidth(1.0)
            ctx.strokePath()
        }
    }
    /// 绘制房间名
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawName(ctx:CGContext,room:RoomModel){
        
        UIGraphicsPushContext(ctx)
        let str = room.roomType.rawValue as String
        let strSubAttr:[NSAttributedString.Key : Any] = [.font: UIFont.systemFont(ofSize: 8),.foregroundColor: UIColor.gray]
        str.draw(at: room.getRoomNamePoint(), withAttributes: strSubAttr)
        UIGraphicsPopContext()
    }
    
    /// 绘制路由图标
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 户型图模型
    func drawRouter(floor:FloorModel,ctx:CGContext){
        for routerPoint in floor.routerPoints{
            let wifiRect = routerPoint.getRouterRect()
            let image = UIImage.init(named: "home_alarm_fire")
            image?.draw(in: wifiRect)
            let style = NSMutableParagraphStyle.default.mutableCopy() as! NSMutableParagraphStyle
            style.alignment = .center
            let routerName = NSMutableAttributedString.init(string: routerPoint.name)
            let attrs:[NSAttributedString.Key : Any] = [.font: UIFont.systemFont(ofSize: 8),.foregroundColor: UIColor.black,.paragraphStyle:style]
            routerName.addAttributes(attrs, range: .init(location: 0, length: routerName.length))
            let size = routerName.boundingRect(with: CGSize.init(width: 300, height: 20), options: NSStringDrawingOptions.usesFontLeading, context: nil)
            let wifiPoint = CGPoint.init(x: routerPoint.x, y: routerPoint.y)
            let rect = CGRect.init(x: wifiPoint.x-size.width*0.5-2, y: wifiPoint.y, width: size.width+4, height: 10)
            
            let path = UIBezierPath.init(roundedRect: rect, cornerRadius: 2)
            ctx.setFillColor(UIColor.white.withAlphaComponent(0.5).cgColor)
            path.fill()
            routerName.draw(in: rect)
        }
    }
    
    /// 绘制人图标
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 户型图模型
    func drawPeople(room:RoomModel,ctx:CGContext){
        let peopleRect = room.getTestPeopleRect()
        let image = UIImage.init(named: "per_invite_local")
        image?.draw(in: peopleRect)
    }
    
    //总体绘制
    func draw(_ layer: CALayer, in ctx: CGContext) {
        guard let floorModel = self.floorModel else{return}
        for room in floorModel.rooms{
            self.drawFrame(ctx: ctx,room:room)
            self.drawName(ctx: ctx, room: room)
        }
        self.drawRouter(floor: floorModel, ctx: ctx)
        guard let testingRoom = floorModel.rooms.first(where: { roomModel in
            roomModel.testRssi == nil
        }) else{return}
        if self.showPerson{
            self.drawPeople(room: testingRoom, ctx: ctx)
        }
    }
}
