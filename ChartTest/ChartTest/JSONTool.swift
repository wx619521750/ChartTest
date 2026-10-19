//
//  JSONTool.swift
//  AztechKylaS
//
//  Created by 王星鑫 on 2020/7/17.
//  Copyright © 2020 Aztech Group. All rights reserved.
//

import UIKit

//Copyable 协议 实现本协议可以使用copy函数复制一个全新的对象
public protocol Copyable:AnyObject{
    func copy() -> Self?
}
public extension Copyable where Self:Codable{
    
    /// 深拷贝一个Codable对象
    /// - Returns: 拷贝的对象
    func copy() -> Self?{
        let dic = JSONTool.encoder(toDictionary: self)
        guard let dic = dic else{
            return nil
        }
        return JSONTool.decode(Self.self, param: dic)
    }
}

public class JSONTool: NSObject {
    
    /// 字典转json字符串
    /// - Parameter dic: 字典
    /// - Returns: json字符串
   public static func stringFormDic(dic: [String: Any]) -> String? {
        let data = try! JSONSerialization.data(withJSONObject: dic, options: [])
        let str = String.init(data: data, encoding: .utf8)
        return str
    }
    
    /// 数组转json字符串
    /// - Parameter arr: 数组
    /// - Returns: json字符串
    public static func stringFormArr(arr: [Any]) -> String? {
        let data = try! JSONSerialization.data(withJSONObject: arr, options: [])
        let str = String.init(data: data, encoding: .utf8)
        return str
    }

    
    /// json字符串转字典
    /// - Parameter str: json字符串
    /// - Returns: 字典
    @objc public static func dicFormString(str: String) -> [String: Any]? {
        let data = str.data(using: .utf8)
        let dic = try? JSONSerialization.jsonObject(with: data!, options: JSONSerialization.ReadingOptions.mutableContainers)
        return dic as? [String: Any]
    }
    
    /// Json字符串转数组
    /// - Parameter str: json字符串
    /// - Returns: 数组
    static func arrFromString(str:String)->[Any]?{
        let data = str.data(using: .utf8)
        let dic = try! JSONSerialization.jsonObject(with: data!, options: JSONSerialization.ReadingOptions.mutableContainers)
        return dic as? [Any]
    }

    
    /// 字典转模型
    /// - Parameters:
    ///   - type: 模型类型
    ///   - param: 模型
    /// - Returns: 返回模型
    public static func decode<T>(_ type: T.Type, param: [String: Any]) -> T? where T: Decodable {
        guard let jsonData = self.getJsonData(with: param)else {
            return nil
        }
        guard let model = try? JSONDecoder().decode(type, from: jsonData)else {
            return nil
        }
        return model
    }
    
    /// 数组转模型
    /// - Parameters:
    ///   - type: 模型类型
    ///   - array: 数组
    /// - Returns: 返回数组
    public static func decode<T>(_ type: T.Type, array: [[String: Any]]) -> [T]? where T: Decodable {
        if let data = self.getJsonData(with: array) {
            if let models = try?JSONDecoder().decode([T].self, from: data) {
                return models
            }
        } else {
            print("模型转换->转换data失败")
        }
        return nil
    }
    
    /// json模型转data
    /// - Parameter param: json模型
    /// - Returns: data
    private static func getJsonData(with param: Any) -> Data? {
        if !JSONSerialization.isValidJSONObject(param) {
            return nil
        }
        guard let data = try?JSONSerialization.data(withJSONObject: param, options: [])else {
            return nil
        }
        return data
    }
    
    /// 模型转字符串
    /// - Parameter model: 模型
    /// - Returns: 字符串
    public static func encoder<T>(toString model: T) -> String? where T: Encodable {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(model)else {
            return nil
        }
        guard let jsonStr = String(data: data, encoding: .utf8)else {
            return nil
        }
        return jsonStr
    }
    
    /// 模型转字典
    /// - Parameter model: 模型
    /// - Returns: 字典
    public static func encoder<T>(toDictionary model: T) -> [String: Any]? where T: Encodable {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(model)else {
            return nil
        }
        guard let dict = try?JSONSerialization.jsonObject(with: data, options: .mutableLeaves)as? [String: Any]else {
            return nil
        }
        return dict
    }
    
    /// 模型数组转字典数组
    /// - Parameter models: 模型数组
    /// - Returns: 字典数组
    public static func encoder<T>(toDictionaryArray models: [T]) -> [[String: Any]]? where T: Encodable {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        
        do {
            let data = try encoder.encode(models)
            guard let dictArray = try JSONSerialization.jsonObject(with: data, options: .mutableLeaves) as? [[String: Any]] else {
                return nil
            }
            return dictArray
        } catch {
            print("模型数组转字典数组失败: \(error)")
            return nil
        }
    }

}
