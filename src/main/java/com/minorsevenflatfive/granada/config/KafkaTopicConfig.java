package com.minorsevenflatfive.granada.config;

import org.apache.kafka.clients.admin.AdminClientConfig;
import org.apache.kafka.clients.admin.NewTopic;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.kafka.config.TopicBuilder;
import org.springframework.kafka.core.KafkaAdmin;

import java.util.HashMap;
import java.util.Map;

/**
 * Kafka Topic Configuration
 * Defines all topics used in the Granada chat platform
 */
@Configuration
public class KafkaTopicConfig {

    @Value("${spring.kafka.bootstrap-servers}")
    private String bootstrapServers;

    @Bean
    public KafkaAdmin kafkaAdmin() {
        Map<String, Object> configs = new HashMap<>();
        configs.put(AdminClientConfig.BOOTSTRAP_SERVERS_CONFIG, bootstrapServers);
        return new KafkaAdmin(configs);
    }

    /**
     * Main chat messages topic
     * Partitioned by roomId to ensure ordering within rooms
     * 30 days retention for message history
     */
    @Bean
    public NewTopic chatMessagesTopic() {
        return TopicBuilder.name("chat.messages")
                .partitions(30)
                .replicas(1)
                .config("retention.ms", String.valueOf(30L * 24 * 60 * 60 * 1000)) // 30 days
                .config("compression.type", "snappy")
                .build();
    }

    /**
     * Typing indicators topic
     * Short-lived events with 1 hour retention
     */
    @Bean
    public NewTopic typingIndicatorsTopic() {
        return TopicBuilder.name("chat.typing-indicators")
                .partitions(3)
                .replicas(1)
                .config("retention.ms", String.valueOf(1L * 60 * 60 * 1000)) // 1 hour
                .config("compression.type", "snappy")
                .build();
    }

    /**
     * Read receipts topic
     * 7 days retention
     */
    @Bean
    public NewTopic readReceiptsTopic() {
        return TopicBuilder.name("chat.read-receipts")
                .partitions(10)
                .replicas(1)
                .config("retention.ms", String.valueOf(7L * 24 * 60 * 60 * 1000)) // 7 days
                .config("compression.type", "snappy")
                .build();
    }

    /**
     * User events topic
     * Log compaction enabled to keep latest user state
     * 90 days retention
     */
    @Bean
    public NewTopic userEventsTopic() {
        return TopicBuilder.name("user.events")
                .partitions(5)
                .replicas(1)
                .config("retention.ms", String.valueOf(90L * 24 * 60 * 60 * 1000)) // 90 days
                .config("cleanup.policy", "compact")
                .config("compression.type", "snappy")
                .build();
    }

    /**
     * Notification events topic
     * 3 days retention
     */
    @Bean
    public NewTopic notificationEventsTopic() {
        return TopicBuilder.name("notification.events")
                .partitions(5)
                .replicas(1)
                .config("retention.ms", String.valueOf(3L * 24 * 60 * 60 * 1000)) // 3 days
                .config("compression.type", "snappy")
                .build();
    }

    /**
     * Analytics topic for Kafka Streams
     * 1 year retention for historical analysis
     */
    @Bean
    public NewTopic analyticsTopic() {
        return TopicBuilder.name("chat.analytics")
                .partitions(10)
                .replicas(1)
                .config("retention.ms", String.valueOf(365L * 24 * 60 * 60 * 1000)) // 1 year
                .config("compression.type", "snappy")
                .build();
    }

    /**
     * Dead letter topic for failed message processing
     * 30 days retention for troubleshooting
     */
    @Bean
    public NewTopic deadLetterTopic() {
        return TopicBuilder.name("granada.dead-letter-queue")
                .partitions(3)
                .replicas(1)
                .config("retention.ms", String.valueOf(30L * 24 * 60 * 60 * 1000)) // 30 days
                .build();
    }
}
