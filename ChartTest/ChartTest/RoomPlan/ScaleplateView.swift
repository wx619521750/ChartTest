//
//  ScaleplateView.swift
//  CoreGraphic
//
//  Created by 王星鑫 on 2022/12/14.
//

import UIKit

class ScaleplateView: UIView {
    private let distances:[CGFloat] = [1,2,5,10,20,50]
    private let distancesStr:[String] = ["1m","2m","5m","10m","20m","50m"]
    private var currentIndex = 0
    //屏幕上一个点对应现实中多少米 默认一个点对应0.1米
    var scale:CGFloat = 0.1{
        didSet{
            self.updateUI()
        }
    }
    override init(frame: CGRect) {
        super.init(frame: frame)
        initUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func initUI(){
        self.backgroundColor = .clear
    }
    
    func updateUI(){
        if let index = distances.firstIndex(where: { distance in
            distance/scale <= 100 && distance/scale >= 50
        }){
            self.currentIndex = index
        }
        self.setNeedsDisplay()
        
    }
    
    override func draw(_ rect: CGRect) {
        let ctx = UIGraphicsGetCurrentContext()
        ctx?.move(to: .init(x: 2, y: 22))
        ctx?.addLine(to: .init(x: 2, y: 42))
        ctx?.addLine(to: .init(x: 2+distances[currentIndex]/scale, y: 42))
        ctx?.addLine(to: .init(x: 2+distances[currentIndex]/scale, y: 22))
        ctx?.setStrokeColor(UIColor.black.cgColor)
        ctx?.setLineWidth(2)
        ctx?.strokePath()
        
        let str = distancesStr[currentIndex] as NSString
        var style = NSMutableParagraphStyle.default.mutableCopy() as! NSMutableParagraphStyle
        style.alignment = .center
        let Attributes = [
            NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12),
            NSAttributedString.Key.foregroundColor: UIColor.black,
            NSAttributedString.Key.paragraphStyle : style
        ]
        str.draw(in: .init(x: 2, y: 12, width: distances[currentIndex]/scale, height: distances[currentIndex]/scale),withAttributes: Attributes)
        
    }

}
