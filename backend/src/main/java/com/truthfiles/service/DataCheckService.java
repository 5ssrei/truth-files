package com.truthfiles.service;

import com.truthfiles.config.PoliceDbProperties;
import com.truthfiles.dto.DataCheckDto;
import com.truthfiles.dto.DataCheckResultDto;
import com.truthfiles.dto.DataChecksDto;
import com.truthfiles.dto.EvidenceDto;
import com.truthfiles.entity.ActionType;
import com.truthfiles.entity.CaseDataCheck;
import com.truthfiles.entity.CaseEvidence;
import com.truthfiles.entity.DataAnswerType;
import com.truthfiles.entity.Evidence;
import com.truthfiles.entity.InvestigationLog;
import com.truthfiles.entity.UserCaseProgress;
import com.truthfiles.entity.UserDataCheck;
import com.truthfiles.entity.UserEvidence;
import com.truthfiles.exception.ApiException;
import com.truthfiles.policedb.CellCounts;
import com.truthfiles.policedb.GroupCount;
import com.truthfiles.policedb.QuerySpec;
import com.truthfiles.policedb.TrafficSnapshot;
import com.truthfiles.policedb.TrafficSqlEvaluator;
import com.truthfiles.repository.CaseDataCheckRepository;
import com.truthfiles.repository.CaseEvidenceRepository;
import com.truthfiles.repository.EvidenceRepository;
import com.truthfiles.repository.InvestigationLogRepository;
import com.truthfiles.repository.UserDataCheckRepository;
import com.truthfiles.repository.UserEvidenceRepository;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.text.NumberFormat;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 警政資料庫查證任務。標準答案不存在任何地方：玩家送出時，依機密的 query_spec
 * 直接用 SQL 從 open_traffic_accidents 即時計算，再和玩家的答案比對。
 */
@Service
public class DataCheckService {

    private final ProgressService progressService;
    private final CaseDataCheckRepository checkRepo;
    private final UserDataCheckRepository userCheckRepo;
    private final CaseEvidenceRepository caseEvidenceRepo;
    private final EvidenceRepository evidenceRepo;
    private final UserEvidenceRepository userEvidenceRepo;
    private final InvestigationLogRepository logRepo;
    private final TrafficSqlEvaluator sql;
    private final TrafficSnapshot snapshot;
    private final PoliceDbService policeDb;
    private final PoliceDbProperties props;

    public DataCheckService(ProgressService progressService, CaseDataCheckRepository checkRepo,
                            UserDataCheckRepository userCheckRepo, CaseEvidenceRepository caseEvidenceRepo,
                            EvidenceRepository evidenceRepo, UserEvidenceRepository userEvidenceRepo,
                            InvestigationLogRepository logRepo, TrafficSqlEvaluator sql, TrafficSnapshot snapshot,
                            PoliceDbService policeDb, PoliceDbProperties props) {
        this.progressService = progressService;
        this.checkRepo = checkRepo;
        this.userCheckRepo = userCheckRepo;
        this.caseEvidenceRepo = caseEvidenceRepo;
        this.evidenceRepo = evidenceRepo;
        this.userEvidenceRepo = userEvidenceRepo;
        this.logRepo = logRepo;
        this.sql = sql;
        this.snapshot = snapshot;
        this.policeDb = policeDb;
        this.props = props;
    }

    @Transactional(readOnly = true)
    public DataChecksDto list(Long userId, Long progressId) {
        UserCaseProgress p = progressService.owned(userId, progressId, false);
        List<CaseDataCheck> checks = checkRepo.findByCaseIdOrderByCheckOrderAsc(p.getCaseId());
        Map<Long, UserDataCheck> mine = userCheckRepo.findByProgressId(p.getId()).stream()
                .collect(Collectors.toMap(UserDataCheck::getCaseDataCheckId, Function.identity()));
        List<DataCheckDto> dtos = checks.stream().map(c -> {
            UserDataCheck u = mine.get(c.getId());
            List<String> choices = c.getAnswerType() == DataAnswerType.CATEGORY
                    ? snapshot.options().get(QuerySpec.parse(c.getQuerySpec()).groupBy()) : null;
            return new DataCheckDto(c.getId(), c.getCheckOrder(), c.getTitle(), c.getQuestion(), c.getAnswerType(),
                    u != null && u.isSolved(), u == null ? 0 : u.getAttempts(),
                    u != null && u.isSolved() ? u.getSolvedAnswer() : null, choices);
        }).toList();
        int done = (int) dtos.stream().filter(DataCheckDto::completed).count();
        return new DataChecksDto(dtos, done, dtos.size(), policeDb.sources());
    }

    /** 本案的查證是否全部完成（指認前檢查）；回傳 {完成數, 總數}。 */
    public long[] completion(Long caseId, Long progressId) {
        return new long[] {userCheckRepo.countByProgressIdAndSolvedAtIsNotNull(progressId), checkRepo.countByCaseId(caseId)};
    }

    /** 送出查證答案（Transaction＋鎖定進度列；重複答對不會重複解鎖）。 */
    @Transactional
    public DataCheckResultDto answer(Long userId, Long progressId, Long checkId, String rawAnswer) {
        UserCaseProgress p = progressService.owned(userId, progressId, true);
        ProgressService.requireInProgress(p);
        CaseDataCheck check = checkRepo.findByIdAndCaseId(checkId, p.getCaseId())
                .orElseThrow(() -> ApiException.notFound("找不到查證任務"));
        UserDataCheck mine = userCheckRepo.findById(new UserDataCheck.Key(p.getId(), check.getId()))
                .orElseGet(() -> new UserDataCheck(p.getId(), check.getId()));
        long total = checkRepo.countByCaseId(p.getCaseId());

        if (mine.isSolved()) {
            long done = userCheckRepo.countByProgressIdAndSolvedAtIsNotNull(p.getId());
            return new DataCheckResultDto(true, true, mine.getAttempts(), mine.getSolvedAnswer(), null,
                    (int) done, (int) total, "這一題已經查證過了。");
        }

        Truth truth = compute(check);
        boolean correct = truth.matches(rawAnswer.trim()); // 格式錯誤會丟 400，不計次數
        mine.recordAttempt();
        EvidenceDto unlocked = null;
        if (correct) {
            mine.markSolved(truth.display());
            unlocked = unlock(p, check.getUnlockCaseEvidenceId());
        }
        userCheckRepo.save(mine);
        logRepo.save(new InvestigationLog(p.getId(), ActionType.DATA_CHECK, correct ? check.getUnlockCaseEvidenceId() : null,
                null, "第 " + check.getCheckOrder() + " 題：" + (correct ? "correct" : "wrong")));
        userCheckRepo.flush();
        long done = userCheckRepo.countByProgressIdAndSolvedAtIsNotNull(p.getId());
        return new DataCheckResultDto(correct, false, mine.getAttempts(), correct ? truth.display() : null, unlocked,
                (int) done, (int) total, correct ? "查證成功！已解鎖新證據。" : "和警政資料不符，請再查一次。");
    }

    private EvidenceDto unlock(UserCaseProgress p, Long caseEvidenceId) {
        if (userEvidenceRepo.findCaseEvidenceIdsByProgressId(p.getId()).contains(caseEvidenceId)) return null;
        CaseEvidence ce = caseEvidenceRepo.findById(caseEvidenceId).orElseThrow();
        Evidence e = evidenceRepo.findById(ce.getEvidenceId()).orElseThrow();
        UserEvidence ue = userEvidenceRepo.save(new UserEvidence(p.getId(), ce.getId()));
        logRepo.save(new InvestigationLog(p.getId(), ActionType.COLLECT_EVIDENCE, ce.getId(), null, null));
        return new EvidenceDto(ce.getId(), e.getName(), e.getCategory(), e.getDescription(), e.getImageUrl(),
                ce.getFoundLocation(), ue.getCollectedAt());
    }

    // ------------------------------------------------------------------ 即時計算標準答案

    /** 即時算出的標準答案（只在後端；答錯時不回傳）。 */
    record Truth(DataAnswerType type, long count, BigDecimal percent, List<String> winners, long topCount,
                 BigDecimal tolerance) {

        boolean matches(String answer) {
            return switch (type) {
                case INTEGER -> parseInteger(answer) == count;
                case PERCENT -> parsePercent(answer).subtract(percent).abs().compareTo(tolerance) <= 0;
                case CATEGORY -> winners.contains(answer);
            };
        }

        String display() {
            return switch (type) {
                case INTEGER -> NumberFormat.getIntegerInstance(Locale.TAIWAN).format(count) + " 件";
                case PERCENT -> percent.toPlainString() + "%";
                case CATEGORY -> String.join("、", winners) + "（"
                        + NumberFormat.getIntegerInstance(Locale.TAIWAN).format(topCount) + " 件）";
            };
        }
    }

    Truth compute(CaseDataCheck check) {
        QuerySpec spec = QuerySpec.parse(check.getQuerySpec());
        BigDecimal tol = check.getTolerance() == null ? BigDecimal.ZERO : check.getTolerance();
        return switch (spec.measure()) {
            case COUNT -> new Truth(check.getAnswerType(), sql.count(spec.filter()).accidents(), null, List.of(), 0, tol);
            case SHARE -> {
                CellCounts part = sql.count(spec.filter());
                CellCounts whole = sql.count(spec.base());
                if (whole.accidents() == 0) throw new IllegalStateException("查證任務的母數為 0：" + check.getId());
                BigDecimal pct = BigDecimal.valueOf(part.accidents() * 100)
                        .divide(BigDecimal.valueOf(whole.accidents()), 1, RoundingMode.HALF_UP);
                yield new Truth(check.getAnswerType(), part.accidents(), pct, List.of(), 0, tol);
            }
            case TOP -> {
                List<GroupCount> groups = sql.groupBy(spec.filter(), spec.groupBy());
                if (groups.isEmpty()) throw new IllegalStateException("查證任務沒有資料：" + check.getId());
                long top = groups.get(0).accidents();
                List<String> winners = groups.stream().filter(g -> g.accidents() == top).map(GroupCount::label).toList();
                yield new Truth(check.getAnswerType(), 0, null, winners, top, tol);
            }
        };
    }

    static long parseInteger(String s) {
        String t = s.replaceAll("[,，\\s件]", "");
        if (!t.matches("\\d{1,12}")) throw ApiException.badRequest("請填入整數，例如 12345");
        return Long.parseLong(t);
    }

    static BigDecimal parsePercent(String s) {
        String t = s.replaceAll("[%％\\s]", "");
        if (!t.matches("\\d{1,3}(\\.\\d{1,3})?")) throw ApiException.badRequest("請填入百分比數字，例如 12.3");
        return new BigDecimal(t);
    }
}
