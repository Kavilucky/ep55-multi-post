-- Один пост, четыре площадки (эпизод 55, пример, не запускался на живом PostgreSQL).
-- Запись создаётся после проверки версий и ждёт нажатия автора. Захват записи одним UPDATE защищает от двойной публикации.

CREATE TABLE IF NOT EXISTS posts (
    id           bigserial PRIMARY KEY,
    created_at   timestamptz NOT NULL DEFAULT now(),
    chat_id      bigint      NOT NULL,                    -- чат автора из списка доступа
    source_text  text        NOT NULL,                    -- исходный черновик
    media_type   text        NOT NULL DEFAULT '' CHECK (media_type IN ('', 'photo', 'video')),
    file_id      text        NOT NULL DEFAULT '',         -- идентификатор файла в Telegram, сам файл не хранится
    versions     jsonb       NOT NULL,                    -- четыре версии, прошедшие проверку кодом
    attempts     int         NOT NULL CHECK (attempts BETWEEN 1 AND 3),
    status       text        NOT NULL DEFAULT 'pending'
                 CHECK (status IN ('pending', 'publishing', 'published', 'partial', 'failed', 'rejected')),
    decided_by   text,                                    -- Telegram id нажавшего кнопку
    decided_at   timestamptz,
    result       jsonb,                                   -- итог по каждой площадке
    -- вторая линия проверки: все четыре ключа на месте
    CONSTRAINT versions_keys CHECK (versions ?& array['telegram', 'vk', 'extra', 'tiktok'])
);
CREATE INDEX IF NOT EXISTS posts_status_idx ON posts (status, created_at);

-- Если сценарий упал во время отправки, запись останется в статусе publishing. Сначала проверьте площадки, затем решите вручную:
-- UPDATE posts SET status = 'failed' WHERE status = 'publishing' AND decided_at < now() - interval '15 minutes';
