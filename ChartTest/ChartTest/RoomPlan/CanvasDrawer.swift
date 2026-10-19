//
//  CanvasDrawer.swift
//  CoreGraphic
//
//  Created by 王星鑫 on 2022/11/25.
//

import UIKit
class CanvasDrawer: NSObject,CALayerDelegate {
    
    /// floor 模型
    var floorModel:FloorModel?
    
    /// 绘制边框
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawFrame(ctx:CGContext,room:RoomModel){
        let wallLineWidth: CGFloat = 4
        ctx.setLineCap(.round)
        for element in room.roomElements{
            let normalColor = room.isEditing ? UIColor.blue : UIColor.black
            switch element.type {
            case .wall:
                ctx.setLineWidth(wallLineWidth)
                ctx.setStrokeColor(normalColor.cgColor)
                if room.isEditing, let draggingPoint = element.dragingPoint {
                    ctx.setStrokeColor(UIColor.orange.cgColor)
                    ctx.fillEllipse(in: CGRect(x: draggingPoint.x - 3, y: draggingPoint.y - 3, width: 6, height: 6))
                }
                ctx.setLineDash(phase: 0, lengths: [6, 0])
                ctx.move(to: element.startPoint)
                ctx.addLine(to: element.endPoint)
                ctx.strokePath()
            case .door:
                // 门只绘制两端垂直于门段的短线，中间留空。
                ctx.setLineWidth(wallLineWidth)
                ctx.setStrokeColor(normalColor.cgColor)
                let dx = element.endPoint.x - element.startPoint.x
                let dy = element.endPoint.y - element.startPoint.y
                let distance = hypot(dx, dy)
                if distance > 0 {
                    let halfLength = wallLineWidth * 3 * 0.5
                    let perpendicular = CGPoint(x: -dy / distance * halfLength, y: dx / distance * halfLength)
                    ctx.move(to: CGPoint(x: element.startPoint.x - perpendicular.x, y: element.startPoint.y - perpendicular.y))
                    ctx.addLine(to: CGPoint(x: element.startPoint.x + perpendicular.x, y: element.startPoint.y + perpendicular.y))
                    ctx.move(to: CGPoint(x: element.endPoint.x - perpendicular.x, y: element.endPoint.y - perpendicular.y))
                    ctx.addLine(to: CGPoint(x: element.endPoint.x + perpendicular.x, y: element.endPoint.y + perpendicular.y))
                }
                ctx.setLineDash(phase: 0, lengths: [])
                ctx.strokePath()
            case .window:
                // 窗户使用墙体线宽的三分之一绘制完整线段。
                ctx.setLineWidth(wallLineWidth / 3)
                ctx.setStrokeColor(normalColor.cgColor)
                ctx.setLineDash(phase: 0, lengths: [])
                ctx.move(to: element.startPoint)
                ctx.addLine(to: element.endPoint)
                ctx.strokePath()
            case .empty:
                break
            }
        }
    }
    
    
    //    func getRandonColor()->UIColor{
    //        let color: UIColor = UIColor.init(red: (((CGFloat)((arc4random() % 256)) / 255.0)), green: (((CGFloat)((arc4random() % 256)) / 255.0)), blue: (((CGFloat)((arc4random() % 256)) / 255.0)), alpha: 1.0);
    //                return color;
    //    }

    
    /// 绘制房间名
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawName(ctx:CGContext,room:RoomModel){
        
        UIGraphicsPushContext(ctx)
        let str = room.roomType.rawValue as String
        let strSubAttr:[NSAttributedString.Key : Any] = [.font: UIFont.systemFont(ofSize: 8),.foregroundColor: UIColor.gray]
        let style = NSMutableParagraphStyle.default.mutableCopy() as! NSMutableParagraphStyle
        style.alignment = .center
        let size = str.boundingRect(with: CGSize.init(width: 300, height: 20), options: NSStringDrawingOptions.usesFontLeading, attributes: [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12)], context: nil)
        str.draw(at: room.getRoomNamePoint(), withAttributes: strSubAttr)
        UIGraphicsPopContext()
    }
    
    
    /// 绘制编辑状态下的房间填充
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawBody(ctx:CGContext,room:RoomModel){
        for (index,element) in room.roomElements.enumerated(){
            if index == 0{
                ctx.move(to: element.startPoint)
            }
            ctx.addLine(to: element.endPoint)
        }
        ctx.setFillColor(UIColor.blue.withAlphaComponent(0.3).cgColor)
        ctx.fillPath()
    }
    
    /// 绘制编辑状态下小三角形
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawArraw(ctx:CGContext,room:RoomModel){
        //画三角形
        for element in room.roomElements{
            for (index,point) in element.arrow2Points.enumerated(){
                if index == 0{
                    ctx.move(to: point)
                }
                ctx.addLine(to: point)
            }
            for (index,point) in element.arrow1Points.enumerated(){
                if index == 0{
                    ctx.move(to: point)
                }
                ctx.addLine(to: point)
            }
        }
        ctx.setFillColor(UIColor.blue.cgColor)
        ctx.fillPath()
    }
    
    
    /// 绘制楼层范围边框
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 楼层模型
    func drawRange(floor:FloorModel,ctx:CGContext){
        let (minX,minY,maxX,maxY) = floor.getMinMaxXY()
        ctx.setStrokeColor(UIColor.gray.cgColor)
        ctx.setLineWidth(2)
        
        ctx.move(to: .init(x: minX, y: minY-10))
        ctx.addLine(to: .init(x: minX, y: minY-20))
        ctx.addLine(to: .init(x: maxX, y: minY-20))
        ctx.addLine(to: .init(x: maxX, y: minY-10))
        
        ctx.move(to: .init(x: maxX, y: maxY+10))
        ctx.addLine(to: .init(x: maxX, y: maxY+20))
        ctx.addLine(to: .init(x: minX, y: maxY+20))
        ctx.addLine(to: .init(x: minX, y: maxY+10))
        
        ctx.move(to: .init(x: minX-10, y:maxY))
        ctx.addLine(to: .init(x: minX-20, y:maxY))
        ctx.addLine(to: .init(x: minX-20, y:minY))
        ctx.addLine(to: .init(x: minX-10, y:minY))
        
        ctx.move(to: .init(x: maxX+10, y:maxY))
        ctx.addLine(to: .init(x: maxX+20, y:maxY))
        ctx.addLine(to: .init(x: maxX+20, y:minY))
        ctx.addLine(to: .init(x: maxX+10, y:minY))
        
        ctx.strokePath()
    }

    
    /// 总体绘制
    /// - Parameters:
    ///   - layer: 绘制的layer
    ///   - ctx: layer的图形上下文
    func draw(_ layer: CALayer, in ctx: CGContext) {
        guard let floorModel = self.floorModel else{return}
        if floorModel.rooms.count > 0{
            self.drawRange(floor: floorModel,ctx: ctx)
        }
        for room in floorModel.rooms{
            self.drawFrame(ctx: ctx,room:room )
            self.drawName(ctx: ctx, room: room)
            if room.isEditing{
                self.drawBody(ctx: ctx,room: room)
                self.drawArraw(ctx: ctx,room: room)
            }
        }
    }
}
