//
//  FloorThumbnailView.swift
//  WifiMesh
//
//  Created by 王星鑫 on 2023/1/10.
//

import UIKit

class FloorThumbnailView: UIView {
    //    选中状态
    var isSelected = false{
        didSet{
            self.drawer.isSelected = isSelected
            self.setNeedsDisplay()
        }
    }
    //    模型副本 防止绘图代理修改原始数据
    var floorModelCopyed:FloorModel?
    //    绘图代理
    var drawer:FloorThumbnailDrawer = FloorThumbnailDrawer()
    //  floor模型
    var floorModel:FloorModel?{
        didSet{
            self.drawer.floorModel = floorModel
            self.layoutSubviews()
        }
    }
    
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
        self.frame.size = .init(width: 50, height: 50)
    }
    
    //    根据视图大小自适应显示楼层热力图大小
    func updateUI(){
        guard let floorModel = self.floorModel else{return}
        floorModel.transformToCenterToZero()
        var (minX,minY,maxX,maxY) = floorModel.getMinMaxXY()
        let scaleW = (self.bounds.width-5) / (maxX - minX)
        let scaleH = (self.bounds.height-5) / (maxY - minY)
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
