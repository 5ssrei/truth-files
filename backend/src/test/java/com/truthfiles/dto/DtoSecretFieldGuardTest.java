package com.truthfiles.dto;

import static org.assertj.core.api.Assertions.assertThat;

import java.lang.reflect.Field;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import org.junit.jupiter.api.Test;
import org.springframework.context.annotation.ClassPathScanningCandidateComponentProvider;

/**
 * CLAUDE.md 規則 5：機密欄位不得出現在 API 回應。
 * 掃描 dto 套件所有類別（含巢狀 record），確認沒有機密欄位名稱，也不直接引用 entity。
 */
class DtoSecretFieldGuardTest {

    private static final List<String> FORBIDDEN = List.of(
            "secret", "aipersona", "prompt", "keyevidence", "redherring", "points", "password", "hash", "murderer",
            "motive", "method", "explanation");

    /** 只在破案後回傳的 DTO 可以包含答案相關欄位。 */
    private static final Set<Class<?>> REVEAL_ONLY_AFTER_SOLVED = Set.of(SolutionRevealDto.class);

    @Test
    void noDtoExposesSecretFields() throws Exception {
        List<String> violations = new ArrayList<>();
        for (Class<?> dto : dtoClasses()) {
            for (Field f : dto.getDeclaredFields()) {
                if (f.isSynthetic()) continue;
                if (f.getType().getPackageName().equals("com.truthfiles.entity") && !f.getType().isEnum()) {
                    violations.add(dto.getSimpleName() + "." + f.getName() + " 引用 entity");
                }
                // *Request 為 APP 送進來的資料（例如密碼），不會回傳
                if (REVEAL_ONLY_AFTER_SOLVED.contains(dto) || dto.getSimpleName().endsWith("Request")) continue;
                String name = f.getName().toLowerCase(Locale.ROOT);
                FORBIDDEN.stream().filter(name::contains)
                        .forEach(w -> violations.add(dto.getSimpleName() + "." + f.getName()));
            }
        }
        assertThat(violations).as("DTO 不可含機密欄位").isEmpty();
    }

    @Test
    void scannerActuallyFindsDtos() throws Exception {
        assertThat(dtoClasses()).contains(SuspectDto.class, EvidenceDto.class, TrafficStatsDto.County.class);
    }

    private static List<Class<?>> dtoClasses() throws ClassNotFoundException {
        var scanner = new ClassPathScanningCandidateComponentProvider(false) {
            @Override
            protected boolean isCandidateComponent(
                    org.springframework.beans.factory.annotation.AnnotatedBeanDefinition def) {
                return true;
            }
        };
        scanner.addIncludeFilter((reader, factory) -> true);
        List<Class<?>> out = new ArrayList<>();
        for (var bd : scanner.findCandidateComponents("com.truthfiles.dto")) {
            out.add(Class.forName(bd.getBeanClassName()));
        }
        return out;
    }
}
