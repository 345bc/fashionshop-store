package com.huit.zella.permission;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.hibernate.annotations.Nationalized;

@Entity
@Table(name = "permissions")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@FieldDefaults(level = AccessLevel.PRIVATE)
public class Permission {
    @Id
    @Column(length = 80)
    String code;

    @Nationalized
    @Column(length = 150)
    String description;

    @Column(name = "group_name", nullable = false, length = 50)
    String groupName;

    @Column(name = "system_managed", nullable = false)
    boolean systemManaged;

    public Permission(String code, String description, String groupName) {
        this.code = code;
        this.description = description;
        this.groupName = groupName;
    }
}
