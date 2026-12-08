//
//  File.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 4/12/2026.
//

#if canImport(PDFKit)
import Foundation
import PDFKit

public enum PDFLoaderError: Error {
    case invalidPDF
    case badStatus(Int)
}

public struct PDFLoader: DocumentLoader {
    public let url: URL
    
    public init(_ url: URL) {
        self.url = url
    }
    
    public func load() async throws -> [Document] {
        var documents: [Document] = []
        
        let data = try await fetchData()
        guard let pdf = PDFDocument(data: data) else {
            throw PDFLoaderError.invalidPDF
        }
        for i in 0..<pdf.pageCount {
            guard let page = pdf.page(at: i) else { continue }
            let text = page.string ?? ""
            
            documents.append(
                Document(text,
                         metaData: ["source": url.absoluteString,
                                    "page": String(i)])
            )
        }
        return documents
    }
    
    private func fetchData() async throws -> Data {
        if url.isFileURL {
            return try Data(contentsOf: url)
        } else {
            let (data, response) = try await URLSession.shared.data(from: url)
            let result = (response as? HTTPURLResponse)?.statusCode
            guard result == 200 else {
                throw PDFLoaderError.badStatus(result ?? 0)
            }
            return data
        }
            
    }
}
#endif
