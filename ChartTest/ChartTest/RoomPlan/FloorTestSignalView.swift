//
//  FloorTestSignalView.swift
//  WifiMesh
//
//  Created by 王星鑫 on 2023/1/11.
//

import UIKit

class FloorTestSignalView: UIView {

    //    模型副本 防止绘图代理修改原始数据
    var floorModelCopyed:FloorModel?
    //    绘图代理
    var drawer:FloorTestSignalDrawer = FloorTestSignalDrawer()
    //  floor模型
    var floorModel:FloorModel?{
        didSet{
            self.drawer.floorModel = floorModel
        }
    }
    //是否显示小人
    var showPerson = true{
        didSet{
            self.drawer.showPerson = showPerson
        }
    }
    
    
    /// 正在拖拽的路由器
    var dragingRouterPoint:RouterPoint?
    
    //    初始化方法
    override init(frame:CGRect) {
        super.init(frame: frame)
        initUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    //    初始化UI
    func initUI(){
        self.backgroundColor = .white
        self.layer.contentsScale = UIScreen.main.scale
        self.setCorner(corner: 10)
    }
    
    //    根据视图大小自适应显示楼层热力图大小
    func updateUI(){
        guard let floorModel = self.floorModel else{return}
        floorModel.transformToCenterToZero()
        var (minX,minY,maxX,maxY) = floorModel.getMinMaxXY()
        let scaleW = (self.bounds.width-40) / (maxX - minX)
        let scaleH = (self.bounds.height-40) / (maxY - minY)
        floorModel.scale /= scaleW<scaleH ? scaleW:scaleH
        (minX,minY,maxX,maxY) = floorModel.getMinMaxXY()
        self.bounds = CGRect.init(x: -(self.bounds.width*0.5), y: -(self.bounds.height*0.5), width: self.bounds.width, height: self.bounds.height)
    }
    
    //    frame 发生变画的时候去自适应
    override func layoutSubviews() {
        super.layoutSubviews()
        updateUI()
        self.setNeedsDisplay()
    }
    
    
    //    绘制 把绘制任务交给drawer代理
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext()else{return}
        self.drawer.draw(self.layer, in: ctx)
    }
    

}

//MARK: ====视图的点击事件====
extension FloorTestSignalView{
    //选择路由器摆放位置
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        let point = touches.first?.location(in: self) ?? .zero
        guard let _ = self.floorModel?.rooms.first(where: { room in
            GeometryTool.pointInRegion(point: point, region: room.getPointsFromElement())
        })else{
            return
        }
        guard let wifiOriginPoint = self.floorModel?.routerPoints.first(where: { routerPoint in
            return GeometryTool.pointInRegion(point: point, region:routerPoint.getRouterRectPoints())
        })else{
            return
        }
        self.dragingRouterPoint = wifiOriginPoint
        self.dragingRouterPoint?.isdraging = true
    }
    
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        let point = touches.first?.location(in: self) ?? .zero
        guard let _ = self.floorModel?.rooms.first(where: { room in
            GeometryTool.pointInRegion(point: point, region: room.getPointsFromElement())
        })else{
            return
        }
        self.dragingRouterPoint?.x = point.x
        self.dragingRouterPoint?.y = point.y
        self.setNeedsDisplay()

    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let point = touches.first?.location(in: self) ?? .zero
        guard let _ = self.floorModel?.rooms.first(where: { room in
            GeometryTool.pointInRegion(point: point, region: room.getPointsFromElement())
        })else{
            return
        }
        self.dragingRouterPoint?.x = point.x
        self.dragingRouterPoint?.y = point.y
        self.dragingRouterPoint?.isdraging = false
        self.dragingRouterPoint = nil
        self.setNeedsDisplay()

    }
    
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        let point = touches.first?.location(in: self) ?? .zero
        guard let _ = self.floorModel?.rooms.first(where: { room in
            GeometryTool.pointInRegion(point: point, region: room.getPointsFromElement())
        })else{
            return
        }
        self.dragingRouterPoint?.x = point.x
        self.dragingRouterPoint?.y = point.y
        self.dragingRouterPoint?.isdraging = false
        self.dragingRouterPoint = nil
        self.setNeedsDisplay()
    }
    
    
}
