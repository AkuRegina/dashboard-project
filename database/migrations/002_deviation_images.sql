
CREATE TABLE deviation_images (
    image_id BIGSERIAL PRIMARY KEY,
    deviation_id INTEGER NOT NULL
        REFERENCES deviations(deviation_id)
        ON DELETE CASCADE,
    uploaded_by INTEGER NOT NULL
        REFERENCES users(user_id),
    original_filename VARCHAR(255) NOT NULL,
    stored_filename VARCHAR(255) NOT NULL UNIQUE,
    mime_type VARCHAR(100) NOT NULL,
    file_size INTEGER NOT NULL
        CHECK (file_size > 0 AND file_size <= 10485760),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_deviation_images_deviation_id
    ON deviation_images(deviation_id);
