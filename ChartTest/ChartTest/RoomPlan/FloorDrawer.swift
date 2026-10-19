//
//  FloorDrawer.swift
//  CoreGraphic
//
//  Created by 王星鑫 on 2022/12/7.
//

import UIKit
import Foundation
class FloorDrawer: NSObject {
    var showSigal = false
    //    楼层模型
    var floorModel:FloorModel?
    //信号绘制块的大小
    let signalStrengthTrunkSize = CGSize.init(width: 10, height: 10)
    
    
    /// 绘制边框
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawFrame(ctx:CGContext,room:RoomModel){
        for (_,element) in room.roomElements.enumerated(){
            ctx.move(to: element.startPoint)
            ctx.addLine(to: element.endPoint)
            ctx.setStrokeColor(element.type == .window ? UIColor.systemBlue.cgColor : (element.type == .wall ? UIColor.lightGray.cgColor:UIColor.clear.cgColor))
            ctx.setLineWidth(1.0/UIScreen.main.scale)
            ctx.strokePath()
        }
    }
    
    /// 绘制外边框
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawOuterFrame(ctx:CGContext,room:RoomModel){
        
        for (_,element) in room.roomElements.enumerated(){
            if element.type == .empty {
                continue
            }
            ctx.move(to: element.outerStartPoint)
            ctx.addLine(to: element.outerEndPoint)
            ctx.setStrokeColor(element.type == .window ? UIColor.systemBlue.cgColor : (element.type == .wall ? UIColor.lightGray.cgColor:UIColor.clear.cgColor))
            ctx.setLineWidth(2)
            ctx.strokePath()
        }
    }
    
    /// 绘制外边框和内边框的连线
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawOuterFrameToInnerFrameLine(ctx:CGContext,room:RoomModel){
        
        for (_,element) in room.roomElements.enumerated(){
            ctx.move(to: element.outerStartPoint)
            ctx.addLine(to: element.startPoint)
            ctx.setStrokeColor(UIColor.lightGray.cgColor)
            ctx.setLineWidth(1.0/UIScreen.main.scale)
            ctx.strokePath()
        }
    }
    
    /// 绘制墙体
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func fillWall(ctx:CGContext,room:RoomModel){
        
        for (_,element) in room.roomElements.enumerated(){
            if element.type == .door || element.type == .window || element.type == .empty{
                continue
            }
            ctx.move(to: element.outerStartPoint)
            ctx.addLine(to: element.outerEndPoint)
            ctx.addLine(to: element.endPoint)
            ctx.addLine(to: element.startPoint)
            ctx.setFillColor(UIColor.lightGray.withAlphaComponent(0.5).cgColor)
            ctx.fillPath()
        }
    }
    
    ///绘制信号块
    func drawSignalStrength(layer:CALayer,ctx:CGContext,floor:FloorModel){
        guard let floorModel = self.floorModel else{return}
        let bezierPath = UIBezierPath()
        for (room) in floorModel.rooms{
            for (index,element) in room.roomElements.enumerated(){
                if index == 0{
                    bezierPath.move(to: element.startPoint)
                }
                bezierPath.addLine(to: element.endPoint)
            }
        }
        bezierPath.close()
        bezierPath.addClip()
        
        var rect = CGRect.zero
        var x = layer.bounds.origin.x
        while x >= layer.bounds.origin.x && x <= layer.bounds.origin.x + layer.bounds.width{
            var y = layer.bounds.origin.y
            while y >= layer.bounds.origin.y && y <= layer.bounds.origin.y + layer.bounds.height{
                rect = .init(x: x, y: y, width: signalStrengthTrunkSize.width, height: signalStrengthTrunkSize.height)
                let dBm = self.calculateSignalStrength(rect: rect)
                
                ctx.addRect(rect)
                print(dBm)
                ctx.setFillColor(self.getColor(dBm: dBm).cgColor)
                ctx.fillPath()
                
                y += signalStrengthTrunkSize.height
            }
            x += signalStrengthTrunkSize.width
        }
        
        
        
    }
    
    
    ///计算信号强度
    func calculateSignalStrength(rect:CGRect)->CGFloat{
        var maxDbm:CGFloat = -100
        guard let floorModel = self.floorModel else{ return .zero}
        for routerPoint in floorModel.routerPoints{
            let centerPoint = CGPoint.init(x: rect.origin.x + signalStrengthTrunkSize.width*0.5, y: rect.origin.y + signalStrengthTrunkSize.width*0.5)
            let wifiPoint = CGPoint.init(x: routerPoint.x, y: routerPoint.y)
            let centerPoint1 = CGPoint.init(x: centerPoint.x, y: centerPoint.y - 2*self.signalStrengthTrunkSize.height)
            let centerPoint2 = CGPoint.init(x: centerPoint.x, y: centerPoint.y + 2*self.signalStrengthTrunkSize.height)
            let centerPoint3 = CGPoint.init(x: centerPoint.x + 2*self.signalStrengthTrunkSize.height, y: centerPoint.y)
            let centerPoint4 = CGPoint.init(x: centerPoint.x - 2*self.signalStrengthTrunkSize.height, y: centerPoint.y)
            let distance = GeometryTool.getDistance(pointStart: wifiPoint, pointEnd: centerPoint)
            let distance1 = GeometryTool.getDistance(pointStart: centerPoint1, pointEnd: wifiPoint)
            let distance2 = GeometryTool.getDistance(pointStart: centerPoint2, pointEnd: wifiPoint)
            let distance3 = GeometryTool.getDistance(pointStart: centerPoint3, pointEnd: wifiPoint)
            let distance4 = GeometryTool.getDistance(pointStart: centerPoint4, pointEnd: wifiPoint)
            //屏幕上1个point对应0.1米
            let distanceMeter = distance * floorModel.scale
            let distanceMeter1 = distance1 * floorModel.scale
            let distanceMeter2 = distance2 * floorModel.scale
            let distanceMeter3 = distance3 * floorModel.scale
            let distanceMeter4 = distance4 * floorModel.scale
            let dBm = self.getSignalStrength(distance: distanceMeter)
            let dBm1 = self.getSignalStrength(distance: distanceMeter1)
            let dBm2 = self.getSignalStrength(distance: distanceMeter2)
            let dBm3 = self.getSignalStrength(distance: distanceMeter3)
            let dBm4 = self.getSignalStrength(distance: distanceMeter4)
            let  dBmCovered = self.calculateCoveredSignalStrength(dBm: dBm, wifiPoint: wifiPoint, centerPoint: centerPoint)
            let  dBmCovered1 = self.calculateCoveredSignalStrength(dBm: dBm1, wifiPoint: wifiPoint, centerPoint: centerPoint1)
            let  dBmCovered2 = self.calculateCoveredSignalStrength(dBm: dBm2, wifiPoint: wifiPoint, centerPoint: centerPoint2)
            let  dBmCovered3 = self.calculateCoveredSignalStrength(dBm: dBm3, wifiPoint: wifiPoint, centerPoint: centerPoint3)
            let  dBmCovered4 = self.calculateCoveredSignalStrength(dBm: dBm4, wifiPoint: wifiPoint, centerPoint: centerPoint4)
            var tempDbm:CGFloat
            if let room = self.floorModel?.rooms.first(where: { room in
                GeometryTool.pointInRegion(point: centerPoint, region: room.getPointsFromElement())
            }),let dbm = room.testRssi,routerPoint.mac == room.rssiMac{
                tempDbm = (dBmCovered + dBmCovered1 + dBmCovered2 + dBmCovered3 + dBmCovered4 + dbm)/6.0
            }else{
                tempDbm = (dBmCovered + dBmCovered1 + dBmCovered2 + dBmCovered3 + dBmCovered4)*0.2
            }
            maxDbm = maxDbm > tempDbm ? maxDbm:tempDbm
//            return maxDbm
        }
        return maxDbm
        
    }
    
    
    
    /// 计算被遮挡后的信号
    /// - Parameter dBm: 被遮挡后的信号值
    func calculateCoveredSignalStrength(dBm:CGFloat,wifiPoint:CGPoint,centerPoint:CGPoint) -> CGFloat{
        guard let floorModel = self.floorModel else{return dBm}
        var coverUpCount = 0
        for room in floorModel.rooms{
            for element in room.roomElements{
                if GeometryTool.judgeLineCross(A1: wifiPoint, A2: centerPoint, B1: element.startPoint, B2: element.endPoint) && element.type == .wall{
                    coverUpCount += 1
                }
            }
        }
        return dBm - 5.0 * CGFloat(coverUpCount)
    }
    
    
    /// 根据距离和发送功率计算接收信号强度
    /// - Parameters:
    ///   - power: wifi发送功率 单位毫瓦
    ///   - distance: 信号发送点和接收点的距离 单位 米
    /// - Returns: 信号强度
    func getSignalStrength(power:CGFloat = 50,distance:CGFloat)->CGFloat{
        //2.4g 波长 0.125m
        let receivePower = power * GeometryTool.square(0.125)/GeometryTool.square(4*CGFloat.pi)/GeometryTool.square(distance)
        let dBm = 10 * log2(receivePower)/log2(10)
        return dBm
    }
    
    //    //颜色数组
    //      private final String[] colors = new String[]{
    //              "FF3030", //偏红
    //              "EEEE00", //偏黄
    //              "24EC18" //偏绿
    //      };
    //      //颜色距离比例数组
    //      private final float[] percents = new float[]{
    //              0f,
    //              0.7f,
    //              1f
    //      };
    //      //信号强度数组
    //      private final int[] rssis = new int[]{
    //              -100,
    //              -60,
    //              -30
    //      };
    //    #7ECE58  #93E264 #B2E35F #BAE35E #ECEE5F #EFEC5C #F6D752 #F1B94B #ECA448 #F1934D #FF905B 从绿到橙
    
    //  通过dbm获取对应颜色
    func getColor(dBm:CGFloat)->UIColor{
        let location = (dBm+20 + 100)/100.0 > 1 ?1:(dBm+20 + 100)/100.0
        return UIColor.colorInGradient(colors: [.init(hex: 0xFF3030),.init(hex: 0xEEEE00),.init(hex: 0x24EC18)], colorLocations: [0.0,0.7,1.0], location: location)

    }
    
    /// 绘制房间名
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawName(ctx:CGContext,room:RoomModel){
        UIGraphicsPushContext(ctx)
        let str = room.roomType.rawValue as String
        let style = NSMutableParagraphStyle.default.mutableCopy() as! NSMutableParagraphStyle
        style.alignment = .center
        let strSubAttr:[NSAttributedString.Key : Any] = [.font: UIFont.systemFont(ofSize: 8),.foregroundColor: UIColor.gray,.paragraphStyle:style]
        str.draw(at: room.getRoomNamePoint(is3D: true), withAttributes: strSubAttr)
        UIGraphicsPopContext()
    }
    
    /// 绘制房间名
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 房间模型
    func drawSignalIcon(ctx:CGContext,room:RoomModel){
        UIGraphicsPushContext(ctx)
        let point = room.getRoomNamePoint(is3D: true)
        let rect = CGRect.init(x: point.x, y: point.y-8, width: 45, height: 10)
        let path = UIBezierPath.init(roundedRect: rect, cornerRadius: 2)
        ctx.setFillColor(UIColor.init(hex: 0x0069E7).cgColor)
        path.fill()
        var dbmImage:String = "home_wifi_black_0"
        if let dbm = room.testRssi{
            if dbm > -30{
                dbmImage = "home_wifi_black_4"
            }else if dbm > -40{
                dbmImage = "home_wifi_black_3"
            }else if dbm > -50{
                dbmImage = "home_wifi_black_2"
            }else if dbm > -60{
                dbmImage = "home_wifi_black_1"
            }else if dbm > -70{
                dbmImage = "home_wifi_black_0"
            }
        }
        let strSubAttr:[NSAttributedString.Key : Any] = [.font: UIFont.systemFont(ofSize: 8),.foregroundColor: UIColor.lightGray]
        let mutableStr = NSMutableAttributedString.init(string: "Excelent")
        let imageAttatch = NSTextAttachment.init(data: nil, ofType: nil)
        imageAttatch.image = UIImage.init(named: dbmImage)
        imageAttatch.bounds = .init(x: 2, y: -1, width: 8, height: 8)
        let imageStr = NSAttributedString(attachment: imageAttatch)
        mutableStr.insert(imageStr, at: 0)
        mutableStr.addAttributes(strSubAttr, range: .init(location: 0, length: mutableStr.length))
        mutableStr.draw(in: rect)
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
        ctx.setFillColor(UIColor.lightGray.withAlphaComponent(0.3).cgColor)
        ctx.fillPath()
    }
    
    /// 绘制路由图标
    /// - Parameters:
    ///   - ctx: 图形上下文
    ///   - room: 户型图模型
    func drawRouter(floor:FloorModel,ctx:CGContext){
        
        for routerPoint in floor.routerPoints{
            let wifiRect = routerPoint.getRouterRect()
            let image = UIImage.add
            image.draw(in: wifiRect)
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
    
    
    //总体绘制
    func draw(_ layer: CALayer, in ctx: CGContext) {
        ctx.saveGState()
        guard let floorModel = self.floorModel else{return}
        if self.showSigal{
            self.drawSignalStrength(layer: layer, ctx: ctx, floor: floorModel)
        }
        ctx.restoreGState()
        for room in floorModel.rooms{
            if !self.showSigal{
                self.drawBody(ctx: ctx, room: room)
            }
            self.drawFrame(ctx: ctx,room:room )
            self.drawOuterFrame(ctx: ctx, room: room)
            self.drawOuterFrameToInnerFrameLine(ctx: ctx, room: room)
            self.fillWall(ctx: ctx, room: room)
            self.drawName(ctx: ctx, room: room)
            if self.showSigal{
                self.drawSignalIcon(ctx: ctx, room: room)
            }
        }
        if self.showSigal{
            self.drawRouter(floor: floorModel, ctx:ctx)
        }
    }
}


