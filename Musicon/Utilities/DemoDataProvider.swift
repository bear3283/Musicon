//
//  DemoDataProvider.swift
//  Musicon
//
//  Created for App Store Review Demo
//

import Foundation
import SwiftData
import UIKit

@MainActor
class DemoDataProvider {

    /// 사용자 데이터가 이미 존재하는지 확인
    ///
    /// ⚠️ 곡 개수만 보면 안 된다. 예전 구현이 그랬는데, 기존 사용자가 새 기기에
    /// 설치하면 CloudKit 첫 동기화가 끝나기 전이라 곡이 0개로 보이고, 그 틈에
    /// 데모 데이터가 생성되어 iCloud를 통해 **모든 기기로 퍼졌다**.
    /// 곡을 안 쓰고 태그·폴더만 정리해 둔 사용자도 있으므로 전 모델을 확인한다.
    ///
    /// 동기화 타이밍에만 의존하지 않도록, 호출 측(OnboardingView)에서도
    /// 샘플 생성을 사용자가 명시적으로 고르게 한다.
    static func hasExistingData(context: ModelContext) -> Bool {
        let counts = [
            (try? context.fetchCount(FetchDescriptor<Song>())) ?? 0,
            (try? context.fetchCount(FetchDescriptor<Setlist>())) ?? 0,
            (try? context.fetchCount(FetchDescriptor<Tag>())) ?? 0,
            (try? context.fetchCount(FetchDescriptor<Folder>())) ?? 0,
        ]
        return counts.contains { $0 > 0 }
    }

    /// 전체 데모 데이터 생성 (앱스토어 심사 + 첫 실행 샘플 데이터 공용)
    static func createDemoData(context: ModelContext) {
        // 기존 데이터가 하나라도 있으면 생성하지 않는다 (최후 방어선).
        guard !hasExistingData(context: context) else { return }

        // 샘플 태그 생성
        let tags = createDemoTags(context: context)

        // 샘플 곡 생성
        let songs = createDemoSongs(context: context, tags: tags)

        // 샘플 콘티 생성
        createDemoSetlists(context: context, songs: songs, tags: tags)

        // 변경사항 저장
        try? context.save()
    }

    // MARK: - Demo Tags

    private static func createDemoTags(context: ModelContext) -> [Tag] {
        let tagData: [(name: String, colorHex: String)] = [
            ("예배", "#D9A521"),   // 골드
            ("찬양", "#45B7D1"),   // 블루
            ("경배", "#4ECDC4"),   // 틸
            ("팀 연습", "#96CEB4") // 그린
        ]
        let tags = tagData.map { data -> Tag in
            let tag = Tag(name: data.name, colorHex: data.colorHex)
            context.insert(tag)
            return tag
        }
        return tags
    }

    // MARK: - Demo Songs

    private static func createDemoSongs(context: ModelContext, tags: [Tag]) -> [Song] {
        var songs: [Song] = []

        // 곡 1: 나의 가장 낮은 마음
        let song1 = Song(
            title: "나의 가장 낮은 마음",
            tempo: 72,
            key: "G",
            timeSignature: "4/4"
        )
        song1.notes = "부드럽고 경건하게"
        song1.sections = [
            SongSection(type: .intro, order: 0),
            SongSection(type: .verse, order: 1, customLabel: "1"),
            SongSection(type: .verse, order: 2, customLabel: "2"),
            SongSection(type: .chorus, order: 3),
            SongSection(type: .bridge, order: 4),
            SongSection(type: .chorus, order: 5)
        ]
        song1.tags = tags.isEmpty ? [] : [tags[0], tags[2]] // 예배, 경배
        context.insert(song1)
        songs.append(song1)

        // 곡 2: 나의 맘 받으소서
        let song2 = Song(
            title: "나의 맘 받으소서",
            tempo: 80,
            key: "D",
            timeSignature: "4/4"
        )
        song2.notes = "헌신과 경배"
        song2.sections = [
            SongSection(type: .verse, order: 0, customLabel: "1"),
            SongSection(type: .chorus, order: 1),
            SongSection(type: .verse, order: 2, customLabel: "2"),
            SongSection(type: .chorus, order: 3),
            SongSection(type: .bridge, order: 4),
            SongSection(type: .chorus, order: 5)
        ]
        song2.tags = tags.isEmpty ? [] : [tags[0], tags[2]] // 예배, 경배
        context.insert(song2)
        songs.append(song2)

        // 곡 3: 주님의 마음을 품으라
        let song3 = Song(
            title: "주님의 마음을 품으라",
            tempo: 88,
            key: "C",
            timeSignature: "4/4"
        )
        song3.notes = "힘차고 선포적으로"
        song3.sections = [
            SongSection(type: .intro, order: 0),
            SongSection(type: .verse, order: 1, customLabel: "1"),
            SongSection(type: .preChorus, order: 2),
            SongSection(type: .chorus, order: 3),
            SongSection(type: .verse, order: 2, customLabel: "2"),
            SongSection(type: .preChorus, order: 3),
            SongSection(type: .chorus, order: 4)
        ]
        song3.tags = tags.isEmpty ? [] : [tags[1], tags[3]] // 찬양, 팀 연습
        context.insert(song3)
        songs.append(song3)

        // 곡 4: 은혜
        let song4 = Song(
            title: "은혜",
            tempo: 65,
            key: "F",
            timeSignature: "6/8"
        )
        song4.notes = "느리고 묵상적으로"
        song4.sections = [
            SongSection(type: .verse, order: 0, customLabel: "1"),
            SongSection(type: .chorus, order: 1),
            SongSection(type: .verse, order: 2, customLabel: "2"),
            SongSection(type: .chorus, order: 3)
        ]
        song4.tags = tags.isEmpty ? [] : [tags[0]] // 예배
        context.insert(song4)
        songs.append(song4)

        // 곡 5: 주 안에 있는 나에게
        let song5 = Song(
            title: "주 안에 있는 나에게",
            tempo: 120,
            key: "A",
            timeSignature: "4/4"
        )
        song5.notes = "밝고 즐겁게"
        song5.sections = [
            SongSection(type: .intro, order: 0),
            SongSection(type: .verse, order: 1, customLabel: "1"),
            SongSection(type: .chorus, order: 2),
            SongSection(type: .verse, order: 3, customLabel: "2"),
            SongSection(type: .chorus, order: 4),
            SongSection(type: .bridge, order: 5),
            SongSection(type: .chorus, order: 6),
            SongSection(type: .outro, order: 7)
        ]
        song5.tags = tags.isEmpty ? [] : [tags[1], tags[3]] // 찬양, 팀 연습
        context.insert(song5)
        songs.append(song5)

        // 곡 6: 아바 아버지
        let song6 = Song(
            title: "아바 아버지",
            tempo: 76,
            key: "E",
            timeSignature: "4/4"
        )
        song6.notes = "친밀하고 따뜻하게"
        song6.sections = [
            SongSection(type: .verse, order: 0, customLabel: "1"),
            SongSection(type: .chorus, order: 1),
            SongSection(type: .verse, order: 2, customLabel: "2"),
            SongSection(type: .chorus, order: 3)
        ]
        song6.tags = tags.isEmpty ? [] : [tags[0], tags[2]] // 예배, 경배
        context.insert(song6)
        songs.append(song6)

        // 곡 7: 하늘 위에 주님 밖에
        let song7 = Song(
            title: "하늘 위에 주님 밖에",
            tempo: 95,
            key: "Bb",
            timeSignature: "4/4"
        )
        song7.notes = "선포적이고 강렬하게"
        song7.sections = [
            SongSection(type: .intro, order: 0),
            SongSection(type: .verse, order: 1, customLabel: "1"),
            SongSection(type: .preChorus, order: 2),
            SongSection(type: .chorus, order: 3),
            SongSection(type: .instrumental, order: 4),
            SongSection(type: .verse, order: 5, customLabel: "2"),
            SongSection(type: .preChorus, order: 6),
            SongSection(type: .chorus, order: 7),
            SongSection(type: .bridge, order: 8),
            SongSection(type: .chorus, order: 9)
        ]
        song7.tags = tags.isEmpty ? [] : [tags[1], tags[3]] // 찬양, 팀 연습
        context.insert(song7)
        songs.append(song7)

        // 곡 8: 예수 우리 왕이여
        let song8 = Song(
            title: "예수 우리 왕이여",
            tempo: 130,
            key: "G",
            timeSignature: "4/4"
        )
        song8.notes = "경배와 찬양, 힘차게"
        song8.sections = [
            SongSection(type: .intro, order: 0),
            SongSection(type: .verse, order: 1, customLabel: "1"),
            SongSection(type: .chorus, order: 2),
            SongSection(type: .verse, order: 3, customLabel: "2"),
            SongSection(type: .chorus, order: 4),
            SongSection(type: .bridge, order: 5),
            SongSection(type: .chorus, order: 6)
        ]
        song8.tags = tags.isEmpty ? [] : [tags[1], tags[3]] // 찬양, 팀 연습
        context.insert(song8)
        songs.append(song8)

        return songs
    }

    // MARK: - Demo Setlists

    private static func createDemoSetlists(context: ModelContext, songs: [Song], tags: [Tag]) {
        // 콘티 1: 주일 예배
        let setlist1 = Setlist(
            title: "주일 예배",
            performanceDate: Calendar.current.date(byAdding: .day, value: 7, to: Date()),
            notes: "11시 주일 낮 예배"
        )

        var items1: [SetlistItem] = []
        // 예수 우리 왕이여
        if songs.count > 7 {
            let item1 = SetlistItem(order: 0, cloneFrom: songs[7])
            item1.notes = "찬양팀 인트로 2번 반복"
            context.insert(item1)
            items1.append(item1)
        }
        // 주님의 마음을 품으라
        if songs.count > 2 {
            let item2 = SetlistItem(order: 1, cloneFrom: songs[2])
            context.insert(item2)
            items1.append(item2)
        }
        // 하늘 위에 주님 밖에
        if songs.count > 6 {
            let item3 = SetlistItem(order: 2, cloneFrom: songs[6])
            item3.notes = "키 올림: B로 전조"
            item3.key = "B"
            context.insert(item3)
            items1.append(item3)
        }
        // 나의 맘 받으소서
        if songs.count > 1 {
            let item4 = SetlistItem(order: 3, cloneFrom: songs[1])
            item4.notes = "성찬식 전 찬양"
            context.insert(item4)
            items1.append(item4)
        }

        setlist1.items = items1
        setlist1.tags = tags.isEmpty ? [] : [tags[0], tags[1]] // 예배, 찬양
        context.insert(setlist1)

        // 콘티 2: 새벽기도회
        let setlist2 = Setlist(
            title: "새벽기도회",
            performanceDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()),
            notes: "오전 5:30 새벽기도"
        )

        var items2: [SetlistItem] = []
        // 은혜
        if songs.count > 3 {
            let item1 = SetlistItem(order: 0, cloneFrom: songs[3])
            item1.notes = "조용하고 묵상적으로"
            item1.tempo = 60
            context.insert(item1)
            items2.append(item1)
        }
        // 나의 가장 낮은 마음
        if songs.count > 0 {
            let item2 = SetlistItem(order: 1, cloneFrom: songs[0])
            context.insert(item2)
            items2.append(item2)
        }
        // 아바 아버지
        if songs.count > 5 {
            let item3 = SetlistItem(order: 2, cloneFrom: songs[5])
            context.insert(item3)
            items2.append(item3)
        }

        setlist2.items = items2
        setlist2.tags = tags.isEmpty ? [] : [tags[0], tags[2]] // 예배, 경배
        context.insert(setlist2)

        // 콘티 3: 청년부 예배
        let setlist3 = Setlist(
            title: "청년부 예배",
            performanceDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()),
            notes: "금요일 저녁 7시"
        )

        var items3: [SetlistItem] = []
        // 주 안에 있는 나에게
        if songs.count > 4 {
            let item1 = SetlistItem(order: 0, cloneFrom: songs[4])
            item1.notes = "밴드 풀 사운드"
            context.insert(item1)
            items3.append(item1)
        }
        // 예수 우리 왕이여
        if songs.count > 7 {
            let item2 = SetlistItem(order: 1, cloneFrom: songs[7])
            context.insert(item2)
            items3.append(item2)
        }
        // 주님의 마음을 품으라
        if songs.count > 2 {
            let item3 = SetlistItem(order: 2, cloneFrom: songs[2])
            item3.notes = "박수와 함께"
            context.insert(item3)
            items3.append(item3)
        }
        // 나의 맘 받으소서
        if songs.count > 1 {
            let item4 = SetlistItem(order: 3, cloneFrom: songs[1])
            item4.notes = "경배 시간"
            context.insert(item4)
            items3.append(item4)
        }

        setlist3.items = items3
        setlist3.tags = tags.isEmpty ? [] : [tags[1], tags[3]] // 찬양, 팀 연습
        context.insert(setlist3)
    }
}
