//
//  CanvasContentView.swift
//  CoreGraphic
//
//  Created by 王星鑫 on 2022/11/25.
//

import UIKit

/// 画布更新floor 通知代理保存历史记录
protocol CanvasContentViewDelegate:AnyObject{
    func floorDidUpdate()
}

class CanvasContentView:UIView,PopOverViewControllerDelegate{
    /// 代理
    weak var delegate:CanvasContentViewDelegate?
    /// 画布大小
    static let size = CGSize.init(width: 1000, height: 1000)
    ///用于记录手势起始点
    private var pointBeginInSelf:CGPoint?
    ///用于记录手势移动点
    private var pointMovingInSelf:CGPoint?
    ///画布偏移量
    private var originBefore:CGPoint = .zero
    ///正在拖动动room
    private var dragingRoomBefore:RoomModel?
    ///正在拖动的roomElement
    private var dragingElementBefore:RoomElement?
    ///用于标记是否在room或者roomelement 拖动范围内
    private var isBeginPointInEditingRoomDragingRigion = false
    /// 弹框控制器
    private  var popoverVC:PopOverViewController?
    //绘画代理
    let drawer:CanvasDrawer = CanvasDrawer()
    //正在拖动的roomElement
    private var dragingElement:RoomElement?
    //是否是拖动手势，手势移动距离超过5个pt认为是拖动
    private var isDraging = false
    var floorModel:FloorModel?{
        didSet{
            guard let floorModel = self.floorModel else{return}
            self.drawer.floorModel = floorModel
            self.subLayer.setNeedsDisplay()
        }
    }
    ///编辑状态的room
    var editingRoomModel:RoomModel?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        initUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    /// 初始化Ui
    func initUI(){
        self.bounds = .init(x: -CanvasContentView.size.width*0.5, y: -CanvasContentView.size.height*0.5, width: CanvasContentView.size.width, height: CanvasContentView.size.height)
        self.setNeedsDisplay()
        self.layer.addSublayer(subLayer)
    }
    
    //用于绘制户型图的画布
    lazy var subLayer: CALayer = {
        let layer = CALayer()
        layer.bounds = .init(x: -CanvasContentView.size.width*0.5, y: -CanvasContentView.size.height*0.5, width: CanvasContentView.size.width, height: CanvasContentView.size.height)
        layer.position = CGPoint.init(x:-CanvasContentView.size.width*0.5, y:-CanvasContentView.size.height*0.5)
        layer.anchorPoint = CGPoint.init(x: 0.0, y: 0.0)
        layer.backgroundColor = UIColor.clear.cgColor
        layer.contentsScale = UIScreen.main.scale
        layer.delegate = self.drawer
        return layer
    }()
    
    //绘制画布格子
    override func draw(_ rect: CGRect) {
        let ctx = UIGraphicsGetCurrentContext()
        ctx?.setFillColor(UIColor.init(red: 0.99, green: 0.99, blue: 0.99, alpha: 1).cgColor)
        ctx?.addRect(rect)
        ctx?.fillPath()
        var x:CGFloat = rect.origin.x - rect.origin.x.truncatingRemainder(dividingBy: 10)
        var y:CGFloat = rect.origin.y - rect.origin.y.truncatingRemainder(dividingBy: 10)
        while x >= rect.origin.x - 10 && x <= rect.origin.x + rect.width + 10{
            if Int(x)%50 == 0{
                ctx?.setLineWidth(1.0/UIScreen.main.scale)
                ctx?.setStrokeColor(UIColor.gray.cgColor)
            }else{
                ctx?.setLineWidth(1.0/UIScreen.main.scale)
                ctx?.setStrokeColor(UIColor.lightGray.cgColor)
            }
            ctx?.move(to: .init(x: x, y: rect.origin.y))
            ctx?.addLine(to: .init(x: x, y: rect.height + rect.origin.y))
            ctx?.strokePath()
            x += 10
        }
        while y >= rect.origin.y - 10 && y <= rect.height + rect.origin.y + 10{
            if Int(y)%50 == 0{
                ctx?.setLineWidth(1.0/UIScreen.main.scale)
                ctx?.setStrokeColor(UIColor.gray.cgColor)
            }else{
                ctx?.setLineWidth(1.0/UIScreen.main.scale)
                ctx?.setStrokeColor(UIColor.lightGray.cgColor)
            }
            ctx?.move(to: .init(x: rect.origin.x, y: y))
            ctx?.addLine(to: .init(x: rect.width + rect.origin.x, y: y))
            ctx?.strokePath()
            y += 10
        }
    }
}

//MARK: ====手势处理逻辑====
extension CanvasContentView{
    ///手势开始
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        self.isDraging = false
        self.originBefore = self.frame.origin
        self.pointBeginInSelf = touches.first?.location(in: self)
        self.pointMovingInSelf = touches.first?.location(in: self)
        
        guard let editingRoomModel = editingRoomModel else{return}
        if let pointBegin = pointBeginInSelf,GeometryTool.pointInRegion(point: pointBegin, region: editingRoomModel.getInnerPointsFromElement()){
            self.isBeginPointInEditingRoomDragingRigion = true
        }else{
            self.isBeginPointInEditingRoomDragingRigion = false
        }
        self.dragingElement?.dragingPoint = nil
        self.dragingElement = editingRoomModel.roomElements.first(where: { element in
            let region = editingRoomModel.getElementDragPoints(element: element)
            guard let pointBeginInSelf = self.pointBeginInSelf else{return false}
            return GeometryTool.pointInRegion(point: pointBeginInSelf, region: region)
        })
        self.dragingElement?.dragingPoint = self.getDividePoint()
        self.dragingRoomBefore = self.editingRoomModel?.copy()
        self.dragingElementBefore = self.dragingElement?.copy()
        self.subLayer.setNeedsDisplay()
        print("pointBegin \(String(describing: self.pointBeginInSelf))")
    }
    
    //手势移动
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        self.pointMovingInSelf = touches.first?.location(in: self)
        self.dragingElement?.dragingPoint = self.getDividePoint()
        print("pointMoving \(String(describing: pointMovingInSelf))")
        guard let pointBegin = self.pointBeginInSelf else{return}
        guard let pointMoving = self.pointMovingInSelf else{return}
        
        //5个像素点之内的
        self.isDraging = (GeometryTool.square(pointBegin.x-pointMoving.x) + GeometryTool.square(pointBegin.y - pointMoving.y)) > GeometryTool.square(5)
        //是拖动手势并且在view的拖动区域内，更新roomview的frame
        if let _ = self.editingRoomModel,isDraging,let _ = self.dragingElement{
            print("拖动边框区域")
            self.updateRoomElementPosition()
        }else if let _ = self.editingRoomModel,isDraging,self.isBeginPointInEditingRoomDragingRigion{
            //是否在编辑中的room的拖动范围
            self.updateRoomFrame()
        }
    }
    //手势停止
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        ///滑动距离不超过5就判断为点击手势
        self.pointMovingInSelf = touches.first?.location(in: self)
        self.dragingElement?.dragingPoint = self.getDividePoint()
        print("pointMoving \(String(describing: pointMovingInSelf))")
        //5个像素点之内的
        guard let pointBegin = self.pointBeginInSelf else{return}
        guard let pointMoving = self.pointMovingInSelf else{return}
        self.isDraging = (GeometryTool.square(pointBegin.x-pointMoving.x) + GeometryTool.square(pointBegin.y - pointMoving.y)) > GeometryTool.square(5)
        if !self.isDraging,self.dragingElement == nil{
            print("点击中心区域")
            self.selectRoom(beginPoint: pointBegin)
            return
        }
        if !self.isDraging,let _ = self.dragingElement{
            print("点击边框区域区域")
            self.showRoomElementOptions()
            return
        }
        self.delegate?.floorDidUpdate()
        
    }
    
    
    
    //手势取消，逻辑同手势停止
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        ///滑动距离不超过5就判断为点击手势
        self.pointMovingInSelf = touches.first?.location(in: self)
        self.dragingElement?.dragingPoint = self.getDividePoint()
        print("pointMoving \(String(describing: pointMovingInSelf))")
        //5个像素点之内的
        guard let pointBegin = self.pointBeginInSelf else{return}
        guard let pointMoving = self.pointMovingInSelf else{return}
        self.isDraging = (GeometryTool.square(pointBegin.x-pointMoving.x) + GeometryTool.square(pointBegin.y - pointMoving.y)) > GeometryTool.square(5)
        if !self.isDraging,self.dragingElement == nil{
            print("点击中心区域")
            self.selectRoom(beginPoint: pointBegin)
            return
        }
        if !self.isDraging,let _ = self.dragingElement{
            print("点击边框区域区域")
            self.showRoomElementOptions()
            return
        }
        self.delegate?.floorDidUpdate()
    }
    
    //选中room，选中的room进入编辑状态
    func selectRoom(beginPoint:CGPoint){
        guard let floorModel = self.floorModel else{return}
        self.editingRoomModel = nil
        for room in floorModel.rooms{
            let rigion = room.getPointsFromElement()
            if  GeometryTool.pointInRegion(point: beginPoint, region: rigion){
                self.editingRoomModel?.isEditing = false
                self.editingRoomModel = room
                self.editingRoomModel?.isEditing = true
                self.showRoomOptions()
            }else{
                room.isEditing = false
            }
        }
        self.subLayer.setNeedsDisplay()
    }
    
    //显示房间弹框选项
    func showRoomOptions(){
        let titles = ["Modify_type","Delete_Room"]
        self.popoverVC = PopOverViewController.init(titles: titles,size: .init(width: 100, height: titles.count*44),sourceView: self)
        self.popoverVC?.popoverPresentationController?.sourceRect = .init(origin: self.pointBeginInSelf!, size: .zero)
        self.popoverVC?.delegate = self
        self.popoverVC?.tag = 1
        self.currentViewController()?.present(self.popoverVC!, animated: true)
    }
    
    //显示房间元素编辑选项
    func showRoomElementOptions(){
        let titles = ["Set_Wall", "Set_Door", "Set_Window", "Set_Empty", "Divide_Wall"]
        self.popoverVC = PopOverViewController.init(titles: titles,size: .init(width: 100, height: titles.count*44),sourceView: self)
        self.popoverVC?.popoverPresentationController?.sourceRect = .init(origin: self.pointBeginInSelf!, size: .zero)
        self.popoverVC?.delegate = self
        self.popoverVC?.tag = 2
        self.currentViewController()?.present(self.popoverVC!, animated: true)
    }
    
    //显示房间类型编辑选项
    func showRoomTypeOptions(){
        var titles:[String] = [RoomType.livingRoom.rawValue,
                               RoomType.diningRoom.rawValue,
                               RoomType.Kitchen.rawValue,
                               RoomType.mainBedroom.rawValue,
                               RoomType.spareBedroom.rawValue,
                               RoomType.Bathroom.rawValue,
                               RoomType.Balcony.rawValue,
                               RoomType.Hallway.rawValue]
        
        self.popoverVC = PopOverViewController.init(titles: titles,size: .init(width: 120, height: titles.count*44),sourceView: self)
        self.popoverVC?.popoverPresentationController?.sourceRect = .init(origin: self.pointBeginInSelf!, size: .zero)
        self.popoverVC?.delegate = self
        self.popoverVC?.tag = 3
        self.currentViewController()?.present(self.popoverVC!, animated: true)
    }
    //处理编辑选项
    func popOverController(selectIndex: Int) {
        guard let floorModel = self.floorModel else{return}
        if self.popoverVC?.tag == 1{
            if selectIndex == 0{
                self.popoverVC?.dismiss(animated: false,completion: {
                    self.showRoomTypeOptions()
                })
            }
            if selectIndex == 1{
                floorModel.rooms.removeAll { room in
                    room == self.editingRoomModel
                }
            }
            self.popoverVC?.dismiss(animated: true)
            self.subLayer.setNeedsDisplay()
        }else if self.popoverVC?.tag == 2{
            switch selectIndex {
            case 0:
                self.dragingElement?.type = .wall
            case 1:
                self.dragingElement?.type = .door
            case 2:
                self.dragingElement?.type = .window
            case 3:
                self.dragingElement?.type = .empty
            case 4:
                guard let element = self.dragingElement,let dividePoint = self.getDividePoint() else{return}
                self.editingRoomModel?.divideElement(devidePoint: dividePoint, element: element)
            default:
                break
            }
            self.subLayer.setNeedsDisplay()
        }else if self.popoverVC?.tag == 3{
            guard let roomType = RoomType.init(rawValue: self.popoverVC?.titles[selectIndex] ?? "") else{return}
            self.editingRoomModel?.roomType = roomType
            self.subLayer.setNeedsDisplay()
        }
        self.delegate?.floorDidUpdate()
    }
    
    /// 或者分割墙面的点
    /// - Returns: 分割墙面点的坐标
    func getDividePoint()->CGPoint?{
        guard let element = self.dragingElement,let pointBeginInSelf = pointMovingInSelf else{return nil}
        var dividePoint:CGPoint = .zero
        switch dragingElement!.direction.axis{
        case .horizontal:
            dividePoint.x = pointBeginInSelf.x
            dividePoint.y = element.startPoint.y
        case .vertical:
            dividePoint.y = pointBeginInSelf.y
            dividePoint.x = element.startPoint.x
        }
        return dividePoint
    }
    
    
    /// 通过手势更新房间
    func updateRoomFrame(){
        guard let dragingRoomBefore = self.dragingRoomBefore else{return}
        guard let pointMoving = self.pointMovingInSelf,let pointBegin = self.pointBeginInSelf else{return}
        guard let floorModel = self.floorModel else{return}
        let otherRoomModels = floorModel.rooms.filter { room in
            room != self.editingRoomModel
        }
        self.editingRoomModel?.updateRoomFrame(roomModelBefore: dragingRoomBefore,beginPoint:pointBegin, movingPoint: pointMoving,otherRooms: otherRoomModels)
        self.subLayer.setNeedsDisplay()
    }
    
    /// 通过手势更新房间元素
    func updateRoomElementPosition(){
        guard let floorModel = self.floorModel else{return}
        guard let pointMoving = self.pointMovingInSelf,let pointBegin = self.pointBeginInSelf else{return}
        guard let dragingElement = self.dragingElement,let dragingElementBefore = dragingElementBefore else{return}
        var otherElements = [RoomElement]()
        for room in floorModel.rooms{
            let elements = room.roomElements.filter { ele in
                ele != dragingElement
            }
            otherElements.append(contentsOf: elements)
        }
        self.editingRoomModel?.updateElement(beginPoint: pointBegin, movingPoint: pointMoving, element: dragingElement, elementBefore: dragingElementBefore,otherElements:otherElements)
        self.subLayer.setNeedsDisplay()
    }
    
    
}
