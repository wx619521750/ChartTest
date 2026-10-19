//
//  FloorView.swift
//  CoreGraphic
//
//  Created by 王星鑫 on 2022/11/21.
//

import UIKit

class FloorView: UIView {
    //      floorModel 副本，用户绘制
    var floorModelCopyed:FloorModel?
    //      绘图代理
    let drawer:FloorDrawer = FloorDrawer()
    //      floor模型
    var floorModel:FloorModel?{
        didSet{
            self.drawer.floorModel = floorModel
            self.drawer.showSigal = floorModel?.signalTested() ?? false
        }
    }
//    是否显示信号渲染
    var showSigal = false{
        didSet{
            self.drawer.showSigal = showSigal
        }
    }
    
    //    初始化
    override init(frame:CGRect) {
        super.init(frame: frame)
        initUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    //    初始化UI
    func initUI(){
        self.backgroundColor = .init(hex: 0xf9f9f9)
        self.layer.contentsScale = UIScreen.main.scale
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
    

    override func layoutSubviews() {
        super.layoutSubviews()
        updateUI()
        self.setNeedsDisplay()
    }
    
    
    //    绘制 把绘制人物交给drawer代理
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext()else{return}
        self.drawer.draw(self.layer, in: ctx)
    }
    
    
    
}

//MARK: ====视图的点击事件====
//extension FloorView{
//    //选择路由器摆放位置
//    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
//        let point = touches.first?.location(in: self) ?? .zero
//        self.floorModel?.wifiOriginPoint = point
//        self.setNeedsDisplay()
//    }
//}
