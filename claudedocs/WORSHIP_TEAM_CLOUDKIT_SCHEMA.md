# 찬양팀 CloudKit 스키마 명세 & Dev 점검 가이드 (P2)

> 대상: CKShare 비공개 공유 영역(Path A). 컨테이너: `iCloud.com.bear3745.Musicon.v2`
> 저장 위치: 팀장 **Private DB의 팀별 커스텀 존** → CKShare로 공유(P2c)
> ⚠️ Production 배포 전 반드시 Development에서 검증. Production 스키마는 필드 삭제 불가.

---

## 1. 동기화 아키텍처 (P2a)

```
팀별 커스텀 존: zoneName = "team-<teamUUID>"  (ownerName = 현재 사용자)
  └─ 한 팀의 모든 레코드가 이 존에 소속
     → P2c에서 이 존을 CKShare로 공유 = 팀원 접근

업로드(push):   로컬 Team* 변경 → CKRecord → database.modifyRecords(saving:)
다운로드(pull): database.recordZoneChanges(in:since:token) → 로컬 upsert
                serverChangeToken을 존별로 저장(증분 동기화)
```

- **명시적 CloudKit API 사용**(CKSyncEngine 아님) — 단계별 Dev 점검·디버깅 용이성 우선
- **충돌**: `updatedAt` 기준 last-writer-wins (P2b에서 정교화)
- **삭제**: P2a는 saving만. tombstone 기반 삭제 전파는 P2b

---

## 2. 레코드 타입 & 필드 (Development에 생성될 스키마)

> UUID는 모두 String 저장. recordName = 각 레코드의 `id.uuidString`.
> 코드가 첫 저장을 수행하면 Development 스키마가 **자동 생성**됨(수동 생성 불필요).

### WorshipTeam
| 필드 | 타입 |
|------|------|
| id, name, ownerUserID, iconName, colorHex, inviteCode | String |
| createdAt, updatedAt | Date/Time |

### TeamMembership
| 필드 | 타입 |
|------|------|
| id, teamID, userID, displayName, roleRawValue, statusRawValue | String |
| permissionOverrideRaw | Int64 (옵셔널) |
| joinedAt | Date/Time |

### TeamFolder
| 필드 | 타입 |
|------|------|
| id, teamID, name, iconName, colorHex | String |
| parentID | String (옵셔널) |
| sortOrder | Int64 |
| createdAt, updatedAt | Date/Time |

### TeamSong
| 필드 | 타입 |
|------|------|
| id, teamID, title, lastEditedByUserID | String |
| folderID, originPersonalSongID, key, timeSignature, notes, youtubeLink, sectionsJSON, sectionPinsJSON, chordPinsJSON, annotationCanvasSizesJSON | String (옵셔널) |
| tempo | Int64 (옵셔널) |
| sheetMusicImage_0..N, annotation_0..N | Asset |
| sheetMusicImageCount, annotationCount | Int64 |
| createdAt, updatedAt | Date/Time |

### TeamSetlist
| 필드 | 타입 |
|------|------|
| id, teamID, title, lastEditedByUserID | String |
| folderID, originPersonalSetlistID, notes | String (옵셔널) |
| performanceDate | Date/Time (옵셔널) |
| createdAt, updatedAt | Date/Time |

### TeamSetlistItem
| 필드 | 타입 |
|------|------|
| id, setlistID, title | String |
| key, timeSignature, notes, youtubeLink, sectionsJSON, sectionPinsJSON, chordPinsJSON, annotationCanvasSizesJSON | String (옵셔널) |
| order, tempo, sheetMusicImageCount, annotationCount | Int64 |
| sheetMusicImage_0..N, annotation_0..N | Asset |

### TeamChangeLog
| 필드 | 타입 |
|------|------|
| id, teamID, targetTypeRawValue, changeTypeRawValue, targetID, authorUserID, authorName, summaryText | String |
| diffJSON | String (옵셔널) |
| createdAt | Date/Time |

### TeamEditRequest
| 필드 | 타입 |
|------|------|
| id, teamID, targetTypeRawValue, targetID, requesterUserID, requesterName, message, statusRawValue | String |
| proposedDiffJSON, reviewedByUserID | String (옵셔널) |
| createdAt | Date/Time |
| reviewedAt | Date/Time (옵셔널) |

---

## 3. Dev 점검 체크리스트

### 3.1 단일 기기 — 업로드 검증
1. 앱 실행 → 찬양팀 탭 → 팀 생성
2. Xcode 콘솔 로그에서 `[TeamSync]` 업로드 성공 확인
3. **CloudKit Console**(Development) → `iCloud.com.bear3745.Musicon.v2` → Records
   - Zone 선택: `team-<UUID>` 존재 확인
   - `WorshipTeam`, `TeamMembership`(팀장) 레코드 확인

### 3.2 같은 iCloud 계정 2기기 — 다운로드 검증 (CKShare 전 단계)
> 같은 계정의 Private DB는 기기 간 공유됨 → CKShare 없이도 다운로드 로직 검증 가능
1. 기기 A에서 팀 생성 → 업로드
2. 기기 B(같은 Apple ID) 앱 실행 → 수동 새로고침(P2a 트리거)
3. 기기 B 찬양팀 탭에 팀이 나타나는지 확인
4. 콘솔에서 `[TeamSync]` fetch / serverChangeToken 저장 로그 확인

### 3.3 증분 동기화 검증
1. 동기화 1회 후 변경 없이 재동기화 → `moreComing=false`, 변경 0건 로그
2. 팀 이름 수정 → 재동기화 → 해당 레코드만 변경 수신

### 3.4 Production 배포 (모든 Dev 검증 후)
1. CloudKit Console → Development → Deploy Schema Changes
2. 추가된 레코드 타입만 배포되는지 확인(기존 PublicSharedSong/Setlist·CD_* 무변경)
3. ⚠️ 메모리 워크플로 준수: 사용자 확인 → dev import → production 배포

---

## 4. 다음 단계 (P2a 이후)
- **P2b**: 다운로드 충돌 해결 정교화 + 삭제(tombstone) 전파 + 자동 동기화 트리거
- **P2c**: CKShare로 존 공유 + 초대(ShareLink/UICloudSharingController) + 수락 → 진짜 멀티유저
- **P2d**: CKDatabaseSubscription + silent push → 실시간 자동 반영(R2)
