//
//  FloorThumbnailDrawer.swift
//  WifiMesh
//
//  Created by 王星鑫 on 2023/1/10.
//

import UIKit

class FloorThumbnailDrawer: NSObject {
    //    floor 模型
    var floorModel:FloorModel?
    //  选中状态
    var isSelected = false
    //  绘制floor的缩略图
    func drawFrame(ctx:CGContext,room:RoomModel){
        for (_,element) in room.roomElements.enumerated(){
            ctx.move(to: element.startPoint)
            ctx.addLine(to: element.endPoint)
            let wallColor:CGColor = isSelected ? UIColor.hex(0x0069E7).cgColor:UIColor.black.cgColor
            ctx.setStrokeColor(element.type == .window ? UIColor.systemBlue.cgColor : (element.type == .wall ? wallColor:UIColor.clear.cgColor))
            ctx.setLineWidth(1.0)
            ctx.strokePath()
        }
    }
    //总体绘制
    func draw(_ layer: CALayer, in ctx: CGContext) {
        guard let floorModel = self.floorModel else{return}
        for room in floorModel.rooms{
            self.drawFrame(ctx: ctx,room:room )
        }
    }
}
