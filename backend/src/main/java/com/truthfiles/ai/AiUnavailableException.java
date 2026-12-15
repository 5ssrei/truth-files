package com.truthfiles.ai;

/** AI 無法使用（未設定、逾時、供應商錯誤）。訊息只寫入伺服器記錄，不回傳給 APP。 */
public class AiUnavailableException extends RuntimeException {
    public AiUnavailableException(String message) { super(message); }

    public AiUnavailableException(String message, Throwable cause) { super(message, cause); }
}
