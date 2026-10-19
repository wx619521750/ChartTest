//
//  CanvasView.swift
//  CoreGraphic
//
//  Created by 王星鑫 on 2022/11/21.
//

import UIKit
//MARK: ====CanvasView 代理====
protocol CanvasViewDelegate:AnyObject{
    //    用于通知俯视图更新UI
    func canvasView(view:CanvasView,didUpdate HistoryFloor:FloorModel?)
}

class CanvasView: UIScrollView {
    
    
    /// 画布代理
    weak var canvasViewDelegate:CanvasViewDelegate?
    
    /// 当前展示的历史记录
    var currentHistoryFloor:FloorModel?
    
    
    /// 房间模型
    var floorModel:FloorModel? = FloorModel(){
        didSet{
            guard let floorModel = self.floorModel else{return}
            floorModel.transformToCenterToZero()
            self.contentView.floorModel = floorModel
            self.scaleplateView.scale = floorModel.scale
            self.updateOffset()
            //添加到历史记录
            if currentHistoryFloor == nil{
                currentHistoryFloor = floorModel.copy()
            }
        }
    }
    
    //更新模型的位置
    func updateOffset(){
        //        guard let offset = self.floorModel?.offset else{return}
        //        self.contentOffset = offset
    }
    
    //    初始化
    override init(frame: CGRect) {
        super.init(frame: frame)
        initUI()
        self.canCancelContentTouches = false
        self.delegate = self
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    //截图
    func snapshut()->UIImage?{
        let (minX,minY,maxX,maxY) = self.floorModel!.getMinMaxXY()
        let rect = CGRect.init(x: minX+500, y: minY+500, width: maxX-minX, height: maxY-minY)
        //        rect = CGRect.init(x: 100, y: 100, width: 500, height: 500)
        let image = self.contentView.snapshot(rect: rect)
        return image
    }
    //重绘layer
    func refreshLayer(){
        self.contentView.layer.setNeedsDisplay()
        self.contentView.subLayer.setNeedsDisplay()
    }
    
    //把画布移动到户型图的中心位置
    func location(){
        guard let floorModel = self.floorModel else{
            return
        }
        let (minX,minY,maxX,maxY) = floorModel.getMinMaxXY()
        let floorCenterPoint = CGPoint.init(x: (minX + maxX) * 0.5, y: (minY + maxY) * 0.5)
        var  offset = CGPoint.init(x: floorCenterPoint.x+500-self.bounds.width*0.5, y: floorCenterPoint.y+500-self.bounds.height*0.5)
        offset.x = offset.x < 0 ? 0:offset.x
        offset.x = offset.x > (1000 - self.bounds.width) ? (1000 - self.bounds.width):offset.x
        offset.y = offset.y < 0 ? 0:offset.y
        offset.y = offset.y > (1000 - self.bounds.height) ? (1000 - self.bounds.height):offset.y
        self.contentOffset = offset
        self.floorModel?.offset = offset
        
    }
    //历史记录向前
    func historyForward(){
        if let next = self.currentHistoryFloor?.nextHistoryFloor{
            self.currentHistoryFloor = next
            self.floorModel = self.currentHistoryFloor?.copy()
        }
        self.canvasViewDelegate?.canvasView(view: self, didUpdate: self.currentHistoryFloor)
    }
    //历史记录向后
    func historyBackword(){
        if let pre = self.currentHistoryFloor?.preHistoryFloor{
            self.currentHistoryFloor = pre
            self.floorModel = self.currentHistoryFloor?.copy()
        }
        self.canvasViewDelegate?.canvasView(view: self, didUpdate: self.currentHistoryFloor)
        
    }
    
    /// 重置画布，并清空历史记录
    func reset(){
        while currentHistoryFloor?.preHistoryFloor != nil{
            currentHistoryFloor = currentHistoryFloor?.preHistoryFloor
        }
        self.releaseHistoryAfterCurrent()
        currentHistoryFloor?.nextHistoryFloor = nil
        self.floorModel = currentHistoryFloor?.copy()
        self.canvasViewDelegate?.canvasView(view: self, didUpdate: self.currentHistoryFloor)
    }
    
    
    /// 初始化UI
    func initUI(){
        self.bounces = false
        self.addSubview(self.contentView)
        self.contentView.translatesAutoresizingMaskIntoConstraints = false
        self.contentView.leadingAnchor.constraint(equalTo: self.leadingAnchor).isActive = true
        self.contentView.trailingAnchor.constraint(equalTo: self.trailingAnchor).isActive = true
        self.contentView.topAnchor.constraint(equalTo: self.topAnchor).isActive = true
        self.contentView.bottomAnchor.constraint(equalTo: self.bottomAnchor).isActive = true
        
        self.addSubview(scaleplateView)
        scaleplateView.frame.origin = self.contentOffset
        scaleplateView.frame.size = .init(width: 104, height: 44)
    }
    
    /// 画布视图
    lazy var contentView:CanvasContentView = {
        let view = CanvasContentView()
        view.delegate = self
        view.translatesAutoresizingMaskIntoConstraints = false
        view.widthAnchor.constraint(equalToConstant: CanvasContentView.size.width).isActive = true
        view.heightAnchor.constraint(equalToConstant: CanvasContentView.size.height).isActive = true
        return view
    }()
    
    
    /// 比例尺视图
    lazy var scaleplateView: ScaleplateView = {
        let view = ScaleplateView()
        view.scale = self.floorModel?.scale ?? 0.05
        return view
    }()
}

//MARK: ====滚动代理====
extension CanvasView:UIScrollViewDelegate{

//    //滑动停止的时候把位置更新到历史记录
//    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
//        self.floorModel?.offset = scrollView.contentOffset
//        self.floorDidUpdate()
//        
//
//    }
//    //滑动停止的时候把位置更新到历史记录
//    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
//        self.floorModel?.offset = scrollView.contentOffset
//            self.floorDidUpdate()
//    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        scaleplateView.frame.origin = self.contentOffset
    }
}

extension CanvasView:CanvasContentViewDelegate{
    //添加到历史版本
    func floorDidUpdate() {
        self.releaseHistoryAfterCurrent()
        let historyFloor = floorModel?.copy()
        historyFloor?.preHistoryFloor = currentHistoryFloor
        currentHistoryFloor?.nextHistoryFloor = historyFloor
        currentHistoryFloor = historyFloor
        self.canvasViewDelegate?.canvasView(view: self, didUpdate: self.currentHistoryFloor)
    }
    
    /// 释放当前历史记录后面的历史记录
    func releaseHistoryAfterCurrent(){
        var floor = self.currentHistoryFloor
        while floor?.nextHistoryFloor != nil {
            floor?.nextHistoryFloor?.preHistoryFloor = nil
            floor = floor?.nextHistoryFloor
        }
    }
}
