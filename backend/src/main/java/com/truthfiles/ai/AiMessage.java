package com.truthfiles.ai;

/** 送給 AI 的一則對話。USER＝玩家（偵探），MODEL＝AI 扮演的角色。 */
public record AiMessage(Role role, String text) {
    public enum Role { USER, MODEL }

    public static AiMessage user(String text) { return new AiMessage(Role.USER, text); }

    public static AiMessage model(String text) { return new AiMessage(Role.MODEL, text); }
}
