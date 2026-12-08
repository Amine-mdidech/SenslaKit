//
//  DocumentLoader.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 4/12/2026.
//

import Foundation

public protocol DocumentLoader {
    func load() async throws -> [Document]
}
