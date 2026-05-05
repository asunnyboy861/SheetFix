import Foundation
import Compression

final class ZipExtractor {

    enum ZipError: Error {
        case invalidFormat
        case fileNotFound
        case extractionFailed(String)
    }

    static func extract(zipFile: URL, to destination: URL) throws {
        guard FileManager.default.fileExists(atPath: zipFile.path) else {
            throw ZipError.fileNotFound
        }

        let data = try Data(contentsOf: zipFile)
        try extract(data: data, to: destination)
    }

    static func extract(data: Data, to destination: URL) throws {
        guard let eocdOffset = findEndOfCentralDirectory(in: data) else {
            throw ZipError.invalidFormat
        }

        let centralDirOffset = readUInt32(data: data, offset: eocdOffset + 16)
        let centralDirEntries = readUInt16(data: data, offset: eocdOffset + 10)

        var offset = Int(centralDirOffset)

        for _ in 0..<centralDirEntries {
            guard readUInt32(data: data, offset: offset) == 0x02014b50 else {
                throw ZipError.invalidFormat
            }

            let compressionMethod = readUInt16(data: data, offset: offset + 10)
            let compressedSize = Int(readUInt32(data: data, offset: offset + 20))
            let uncompressedSize = Int(readUInt32(data: data, offset: offset + 24))
            let fileNameLength = Int(readUInt16(data: data, offset: offset + 28))
            let extraFieldLength = Int(readUInt16(data: data, offset: offset + 30))
            let fileCommentLength = Int(readUInt16(data: data, offset: offset + 32))
            let localHeaderOffset = Int(readUInt32(data: data, offset: offset + 42))

            let fileNameData = data[offset + 46..<offset + 46 + fileNameLength]
            let fileName = String(data: fileNameData, encoding: .utf8) ?? ""

            offset += 46 + fileNameLength + extraFieldLength + fileCommentLength

            guard !fileName.isEmpty else { continue }

            if fileName.hasSuffix("/") {
                let dirPath = destination.appendingPathComponent(fileName)
                try FileManager.default.createDirectory(at: dirPath, withIntermediateDirectories: true)
                continue
            }

            let localFileNameLength = Int(readUInt16(data: data, offset: localHeaderOffset + 26))
            let localExtraFieldLength = Int(readUInt16(data: data, offset: localHeaderOffset + 28))
            let fileDataOffset = localHeaderOffset + 30 + localFileNameLength + localExtraFieldLength

            let fileOutputPath = destination.appendingPathComponent(fileName)
            let fileDir = fileOutputPath.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: fileDir, withIntermediateDirectories: true)

            if compressedSize == 0 && uncompressedSize == 0 {
                FileManager.default.createFile(atPath: fileOutputPath.path, contents: Data())
                continue
            }

            let compressedData = data[fileDataOffset..<fileDataOffset + compressedSize]

            if compressionMethod == 0 {
                try compressedData.write(to: fileOutputPath)
            } else if compressionMethod == 8 {
                let decompressed = try decompressDeflate(data: Data(compressedData), uncompressedSize: uncompressedSize)
                try decompressed.write(to: fileOutputPath)
            } else {
                throw ZipError.extractionFailed("Unsupported compression method: \(compressionMethod)")
            }
        }
    }

    private static func decompressDeflate(data: Data, uncompressedSize: Int) throws -> Data {
        var outputBuffer = [UInt8](repeating: 0, count: uncompressedSize)
        let inputBuffer = [UInt8](data)

        let result = compression_decode_buffer(
            &outputBuffer,
            uncompressedSize,
            inputBuffer,
            inputBuffer.count,
            nil,
            COMPRESSION_ZLIB
        )

        guard result > 0 else {
            throw ZipError.extractionFailed("Decompression failed")
        }

        return Data(outputBuffer[0..<result])
    }

    private static func findEndOfCentralDirectory(in data: Data) -> Int? {
        let signature: [UInt8] = [0x50, 0x4B, 0x05, 0x06]
        let minOffset = max(0, data.count - 65535 - 22)

        var searchOffset = data.count - 22
        while searchOffset >= minOffset {
            var match = true
            for (i, byte) in signature.enumerated() {
                if data[searchOffset + i] != byte {
                    match = false
                    break
                }
            }
            if match {
                return searchOffset
            }
            searchOffset -= 1
        }
        return nil
    }

    private static func readUInt16(data: Data, offset: Int) -> UInt16 {
        return UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func readUInt32(data: Data, offset: Int) -> UInt32 {
        return UInt32(data[offset]) | (UInt32(data[offset + 1]) << 8) | (UInt32(data[offset + 2]) << 16) | (UInt32(data[offset + 3]) << 24)
    }
}
