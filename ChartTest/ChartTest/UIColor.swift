//
//  UIColor.swift
//  XHFoundation
//
//  Created by Fylian on 2022/3/17.
//  Copyright © 2022 Fylian. All rights reserved.
//

import UIKit

@objc public extension UIColor {
   
    
}

public extension UIColor {
    /// Init a color with red,green,blue,alpha value. eg: UIColor(red: 46, green: 169, blue: 223, alpha: 1.0)
    convenience init(red: Int, green: Int, blue: Int, alpha: CGFloat = 1.0) {
        self.init(red: CGFloat(red)/255.0, green: CGFloat(green)/255.0, blue: CGFloat(blue)/255.0, alpha: alpha)
    }
    
    convenience init (white: Int, alpha: CGFloat = 1.0) {
        self.init(white: CGFloat(white)/255.0, alpha: alpha)
    }
    

    
    /// Get color rgba components in order.
    func getRgba() -> (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        let components = self.cgColor.components
        let numberOfComponents = self.cgColor.numberOfComponents
        
        switch numberOfComponents {
        case 4:
            return (components![0], components![1], components![2], components![3])
        case 2:
            return (components![0], components![0], components![0], components![1])
        default:
            // FIXME: Fallback to black
            return (0, 0, 0, 1)
        }
    }
    
    
    ///在渐变色中取某一点的颜色
    static func colorInGradient(colors:[UIColor],colorLocations:[CGFloat],location:CGFloat)->UIColor{
        guard colors.count > 1&&colorLocations.count > 1&&(location>=0||location<=1) else{return .white}
        var preLocationIndex:Int = 0
        var nextLocationIndex:Int = 0
        if let nextIndex = colorLocations.firstIndex(where: { loc in
            loc >= location
        }){
            nextLocationIndex = nextIndex
            preLocationIndex = (nextLocationIndex - 1) < 0 ? nextLocationIndex:(nextLocationIndex - 1)
        }
        if nextLocationIndex == preLocationIndex{
            return .white
        }
        
        let (r1,g1,b1,a1) = colors[preLocationIndex].getRgba()
        let (r2,g2,b2,a2) = colors[nextLocationIndex].getRgba()
        let progress = (location - colorLocations[preLocationIndex])/(colorLocations[nextLocationIndex] - colorLocations[preLocationIndex])
        let r = r1 + (r2-r1)*progress
        let g = g1 + (g2-g1)*progress
        let b = b1 + (b2-b1)*progress
        let a = a1 + (a2-a1)*progress
//        return UIColor.init(cgColor: .init(red: r, green: g, blue: b, alpha: a))
        return UIColor.init(red: r, green: g, blue: b ,alpha:a)
    }
}

@objc public extension UIColor {
    
    /// 根据值范围为0～255的红绿蓝以及透明度构建颜色
    /// UIColor.rgbColor(255, 0, 0)
    /// - Parameters:
    ///   - red: 0～255
    ///   - green: 0～255
    ///   - blue: 0～255
    ///   - alpha: 0～1.0
    /// - Returns: 根据值范围为0～255的红绿蓝以及透明度构建颜色值
    static func rgbColor(_ red: Int, _ green: Int, _ blue: Int, _ alpha: CGFloat = 1.0) -> UIColor {
        return UIColor(red: CGFloat(red)/255.0, green: CGFloat(green)/255.0, blue: CGFloat(blue)/255.0, alpha: alpha)
    }
    
    /// 根据颜色的十六进制值即透明度构建颜色
    /// UIColor.hexColor(hex: 0xff0000)
    /// - Parameters:
    ///   - hex: 颜色的16进制表示
    ///   - alpha: 0～1.0，透明度
    /// - Returns: 根据颜色的十六进制值构建颜色
    static func hexColor(hex: Int, alpha: CGFloat = 1.0) -> UIColor {
        let red = (hex >> 16) & 0xFF
        let green = (hex >> 8) & 0xFF
        let blue = hex & 0xFF
        
        return rgbColor(red, green, blue, alpha)
    }
    
    /// 根据HSV构建颜色
    /// - Parameters:
    ///   - hue: 色度
    ///   - saturation: 彩度
    ///   - braight: 亮度
    ///   - alpha: 透明度
    /// - Returns: 根据HSV构建颜色
    static func hsvColor(_ hue: CGFloat, _ saturation: CGFloat,_ braight: CGFloat, _ alpha: CGFloat = 1.0) -> UIColor {
        return UIColor(hue: hue, saturation: saturation, brightness: braight, alpha: alpha)
    }

}

public extension UIColor{
    @objc func getHSV() -> HSVModel?{
        var hue: CGFloat = 0.0
        var saturation: CGFloat = 0.0
        var value: CGFloat = 0.0
        var alpha: CGFloat = 0.0
        
        if getHue(&hue, saturation: &saturation, brightness: &value, alpha: &alpha) {
            let hsv = HSVModel()
            hsv.h = hue
            hsv.s = saturation
            hsv.v = value
            return hsv
        }
        return nil
    }
    var HSV:(h: CGFloat, s: CGFloat, v: CGFloat, a: CGFloat)?{
        var hue: CGFloat = 0.0
        var saturation: CGFloat = 0.0
        var value: CGFloat = 0.0
        var alpha: CGFloat = 0.0
        if getHue(&hue, saturation: &saturation, brightness: &value, alpha: &alpha) {
            return (hue,saturation,value,alpha)
        }
        return nil
    }
}

public extension UIColor {
    var coreImageColor: CIColor {
        return CIColor(color: self)
    }
    
    var components: (red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
       let coreImageColor = self.coreImageColor
       return (coreImageColor.red, coreImageColor.green, coreImageColor.blue, coreImageColor.alpha)
    }
}

@objcMembers public class HSVModel:NSObject,Codable{
    public var h: CGFloat = 0.0
    public var s: CGFloat = 0.0
    public var v: CGFloat = 0.0
    public var jsonStr:String?{
//        let tempHsv = HSVModel()
//        tempHsv.h = self.h*360
//        tempHsv.s = self.s*255
//        tempHsv.v = self.v*255
        return JSONTool.encoder(toString: self)
    }
//    var alpha: CGFloat = 0.0
}


    /// RGBA的颜色设置
    func RGB(_ r: CGFloat, g: CGFloat, b: CGFloat) -> UIColor {
        return UIColor(red: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: 1.0)
    }
    
//    @objc func RGBA(_ r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) -> UIColor {
//        return UIColor(red: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: a)
//    }
//
//    @objc func RGBAX(hexValue: UInt) -> UIColor {
//        return UIColor(red: ((CGFloat)((hexValue & 0xFF0000) >> 16)) / 255.0,
//                       green: ((CGFloat)((hexValue & 0xFF00) >> 8)) / 255.0,
//                       blue: ((CGFloat)(hexValue & 0xFF )) / 255.0,
//                       alpha: ((CGFloat)(hexValue >> 24)) / 255.0)
//    }
//
//    @objc func HEXA(hexValue: Int, a: CGFloat) -> (UIColor) {
//        return UIColor(red: ((CGFloat)((hexValue & 0xFF0000) >> 16)) / 255.0,
//                       green: ((CGFloat)((hexValue & 0xFF00) >> 8)) / 255.0,
//                       blue: ((CGFloat)(hexValue & 0xFF)) / 255.0,
//                       alpha: a)
//
//    }
//
//    @objc func HEXA(hexValue: Int) -> (UIColor) {
//        return HEXA(hexValue: hexValue, a: 1.0)
//    }
//
//    @objc func RGB0X(hexValue: Int) -> (UIColor) {
//        return HEXA(hexValue: hexValue, a: 1.0)
//    }

