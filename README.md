<p align="center">
  <img src="https://capsule-render.vercel.app/api?type=waving&color=0:FF9900,45:2563EB,100:16A34A&height=190&section=header&text=2%20Tier%20EC2%20RDS%20VPC&fontSize=40&fontColor=ffffff&animation=fadeIn" alt="2 Tier EC2 RDS VPC Banner" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/AWS-VPC-FF9900?style=for-the-badge&logo=amazon-aws&logoColor=white" alt="AWS VPC" />
  <img src="https://img.shields.io/badge/EC2-Public%20%2B%20Private-2563EB?style=for-the-badge" alt="EC2" />
  <img src="https://img.shields.io/badge/RDS-Private%20Database-16A34A?style=for-the-badge" alt="RDS" />
  <img src="https://img.shields.io/badge/NAT-Private%20Outbound-6D28D9?style=for-the-badge" alt="NAT" />
</p>

# Project 06 (AWS): 2-Tier Infra - EC2 Public + RDS Private in VPC

Welcome to the 2-tier AWS infrastructure project. In this project, you will build a real VPC network with public and private subnets, test public/private EC2 behavior, enable private subnet outbound internet using NAT Gateway, and connect from EC2 to a private RDS database.

> Goal: Understand a real production-style flow: **Public tier for access, private tier for backend/database, NAT for private outbound traffic**.

---

## Project Snapshot

| Area | Details |
|---|---|
| Cloud | AWS |
| Network | Custom VPC |
| Public Tier | Public EC2 in public subnet |
| Private Tier | Private EC2 and RDS in private subnets |
| Internet Access | IGW for public subnet, NAT for private subnet outbound |
| Database | Amazon RDS MySQL private database |
| Final Test | Connect from EC2 to RDS and run SQL queries |

---

## Agenda

1. Create a custom VPC.
2. Create public and private subnets.
3. Create Internet Gateway and public route table.
4. Launch one public EC2 and one private EC2.
5. Test that public EC2 is reachable from your laptop.
6. Test that private EC2 is not directly reachable from the internet.
7. Create NAT Gateway in public subnet.
8. Attach NAT route to private route table.
9. Test private EC2 outbound internet.
10. Create private RDS database.
11. Connect to RDS from EC2.
12. Create database/table and run `SELECT *`.

---

## Architecture

### Full 2-Tier Architecture

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#efe7ff", "primaryBorderColor": "#6d28d9", "lineColor": "#2563eb", "fontFamily": "Inter, Arial", "tertiaryColor": "#dcfce7"}}}%%
flowchart LR
  classDef user fill:#ffffff,stroke:#111827,stroke-width:1.5px,color:#111827;
  classDef vpc fill:#fef3c7,stroke:#f59e0b,stroke-width:2px,color:#111827;
  classDef pub fill:#dbeafe,stroke:#2563eb,stroke-width:2px,color:#111827;
  classDef priv fill:#dcfce7,stroke:#16a34a,stroke-width:2px,color:#111827;
  classDef db fill:#fee2e2,stroke:#dc2626,stroke-width:2px,color:#111827;
  classDef gw fill:#f1f5f9,stroke:#64748b,stroke-width:2px,color:#111827;

  User["Student Laptop"]
  Internet["Internet"]

  subgraph VPC["Custom VPC"]
    IGW["Internet Gateway"]
    NAT["NAT Gateway"]

    subgraph PublicSubnet["Public Subnet"]
      PublicEC2["Public EC2 Bastion"]
      PublicRT["Public Route Table"]
    end

    subgraph PrivateSubnet["Private Subnet"]
      PrivateEC2["Private EC2"]
      PrivateRT["Private Route Table"]
    end

    subgraph DBSubnets["Private DB Subnets"]
      RDS["Private RDS MySQL"]
    end
  end

  User -->|SSH port 22| PublicEC2
  PublicEC2 -->|SSH private IP| PrivateEC2
  PublicEC2 -->|MySQL port 3306| RDS
  PrivateEC2 -->|MySQL port 3306| RDS

  PublicRT -->|0.0.0.0/0 to IGW| IGW
  IGW --> Internet
  PrivateRT -->|0.0.0.0/0 to NAT| NAT
  NAT --> IGW

  class User user
  class VPC vpc
  class PublicSubnet,PublicEC2,PublicRT pub
  class PrivateSubnet,PrivateEC2,PrivateRT priv
  class DBSubnets,RDS db
  class IGW,NAT,Internet gw
```

### Scenario Flow

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#e0f2fe", "primaryBorderColor": "#0284c7", "lineColor": "#16a34a", "fontFamily": "Inter, Arial", "tertiaryColor": "#fef3c7"}}}%%
flowchart TD
  S1["Scenario 1 - Public EC2"]
  S2["Scenario 2 - Private EC2 before NAT"]
  S3["Scenario 3 - Private EC2 after NAT"]
  S4["Scenario 4 - EC2 to Private RDS"]

  S1 --> A["Student connects to Public EC2 using public IP"]
  S2 --> B["Student cannot connect directly to Private EC2"]
  S3 --> C["Private EC2 gets outbound internet through NAT"]
  S4 --> D["EC2 connects to RDS private endpoint and runs SQL"]
```

---

## SECTION 1: Create VPC

1. Open AWS Console -> search **VPC**.
2. Go to **Your VPCs** -> **Create VPC**.
3. Create VPC only:
   - Name: `two-tier-vpc`
   - IPv4 CIDR: `10.0.0.0/16`

---

## SECTION 2: Create Subnets

Create these subnets inside `two-tier-vpc`:

| Subnet name | CIDR | Type | Example AZ |
|---|---:|---|---|
| `public-subnet-1` | `10.0.1.0/24` | Public | `us-east-1a` |
| `private-app-subnet-1` | `10.0.2.0/24` | Private EC2 | `us-east-1a` |
| `private-db-subnet-1` | `10.0.3.0/24` | Private RDS | `us-east-1a` |
| `private-db-subnet-2` | `10.0.4.0/24` | Private RDS | `us-east-1b` |

RDS needs a DB subnet group with at least two subnets in different Availability Zones.

---

## SECTION 3: Internet Gateway and Public Route

1. Create Internet Gateway:
   - Name: `two-tier-igw`
2. Attach it to `two-tier-vpc`.
3. Create route table:
   - Name: `public-rt`
   - VPC: `two-tier-vpc`
4. Add route:
   - Destination: `0.0.0.0/0`
   - Target: `two-tier-igw`
5. Associate `public-rt` with:
   - `public-subnet-1`

Now anything in public subnet can use the internet gateway.

---

## SECTION 4: Create Private Route Table

1. Create route table:
   - Name: `private-rt`
   - VPC: `two-tier-vpc`
2. Associate it with:
   - `private-app-subnet-1`

At this stage, do not add NAT route yet.

This means private EC2 has no public inbound and no outbound internet yet.

---

## SECTION 5: Launch Public EC2

Launch one Ubuntu EC2:

| Setting | Value |
|---|---|
| Name | `public-ec2` |
| AMI | Ubuntu Server 22.04 LTS |
| Instance type | `t2.micro` |
| VPC | `two-tier-vpc` |
| Subnet | `public-subnet-1` |
| Auto-assign public IP | Enable |

Security Group for public EC2:
- Inbound `SSH 22` from **My IP**
- Outbound all traffic allowed

Test:

```bash
ssh -i your-key.pem ubuntu@<PUBLIC_EC2_PUBLIC_IP>
```

Expected result:
- Public EC2 should connect successfully.

---

## SECTION 6: Launch Private EC2

Launch one Ubuntu EC2:

| Setting | Value |
|---|---|
| Name | `private-ec2` |
| AMI | Ubuntu Server 22.04 LTS |
| Instance type | `t2.micro` |
| VPC | `two-tier-vpc` |
| Subnet | `private-app-subnet-1` |
| Auto-assign public IP | Disable |

Security Group for private EC2:
- Inbound `SSH 22` from **public EC2 security group**
- Outbound all traffic allowed

Test from your laptop:

```bash
ssh -i your-key.pem ubuntu@<PRIVATE_EC2_PRIVATE_IP>
```

Expected result:
- This should not work from your laptop because private EC2 has no public IP and no direct internet route.

Connect through public EC2:

```bash
ssh -i your-key.pem ubuntu@<PUBLIC_EC2_PUBLIC_IP>
ssh ubuntu@<PRIVATE_EC2_PRIVATE_IP>
```

For training, you can copy the private key to public EC2 temporarily, but in real projects prefer AWS Systems Manager Session Manager or a safer bastion setup.

---

## SECTION 7: Add NAT Gateway for Private Outbound Internet

1. Allocate Elastic IP.
2. Create NAT Gateway:
   - Name: `two-tier-nat-gw`
   - Subnet: `public-subnet-1`
   - Elastic IP: select allocated EIP
3. Open `private-rt`.
4. Add route:
   - Destination: `0.0.0.0/0`
   - Target: NAT Gateway

Now private EC2 still cannot be accessed from internet, but it can access the internet outbound.

Test from private EC2:

```bash
ping google.com
```

If ping is blocked in your network, test with:

```bash
curl https://google.com
sudo apt update
```

Expected result:
- Before NAT: private EC2 internet test fails.
- After NAT: private EC2 outbound internet works.

---

## SECTION 8: Create RDS Subnet Group

1. Go to **RDS** -> **Subnet groups**.
2. Create DB subnet group:
   - Name: `two-tier-db-subnet-group`
   - VPC: `two-tier-vpc`
   - Subnets:
     - `private-db-subnet-1`
     - `private-db-subnet-2`

---

## SECTION 9: Create Private RDS MySQL

1. Go to **RDS** -> **Databases** -> **Create database**.
2. Choose:
   - Engine: MySQL
   - Template: Free tier or Dev/Test
   - DB identifier: `two-tier-db`
   - Master username: `admin`
   - Password: choose your password
3. Connectivity:
   - VPC: `two-tier-vpc`
   - DB subnet group: `two-tier-db-subnet-group`
   - Public access: **No**
4. Security group:
   - Create/select `rds-sg`
   - Inbound MySQL `3306` from public EC2 SG or private EC2 SG
5. Create database.

RDS must stay private. Do not enable public access.

---

## SECTION 10: Connect to RDS from EC2

SSH into public EC2:

```bash
ssh -i your-key.pem ubuntu@<PUBLIC_EC2_PUBLIC_IP>
```

Install MySQL client:

```bash
sudo apt update
sudo apt install mysql-client -y
```

Connect to RDS:

```bash
mysql -h <RDS_ENDPOINT> -u admin -p
```

Enter the RDS password.

---

## SECTION 11: Create Database, Table, and Select Data

Inside MySQL:

```sql
CREATE DATABASE trainingdb;

USE trainingdb;

CREATE TABLE students (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(50),
  course VARCHAR(50)
);

INSERT INTO students (name, course)
VALUES
  ('devopsmate', 'AWS');

SELECT * FROM students;
```

Expected output:

```text
+----+------------+--------+
| id | name       | course |
+----+------------+--------+
|  1 | devopsmate | AWS    |
+----+------------+--------+
```

---

## SECTION 12: Cleanup

Delete in this order:

1. RDS database
2. NAT Gateway
3. Elastic IP
4. EC2 instances
5. Route tables
6. Subnets
7. Internet Gateway
8. VPC

Important: NAT Gateway and RDS can create cost. Delete them after practice.

