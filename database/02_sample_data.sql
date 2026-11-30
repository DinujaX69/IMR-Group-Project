/* File 2 of 3 : Sample data. Demo password for every account: Password@123 */
USE AIFreelanceDB;
GO

INSERT INTO Users (Email, PasswordHash, Role) VALUES
  (N'admin@aifreelance.com', 'ca45b9a74ee63f0b703a4d00465cae0b:3db9d461f8aa042c9ef53d8f84371cebe7ab6f0ca3b17ba440434210a38a38b1bfa901c5132874a1417fe2a27740726385f09327182033e86054f9593af28ab3', 'Admin'),
  (N'manager@aifreelance.com', 'cefe05e9adb91c6c7e1b862d8c2d557d:1f9e56d972353481d18bb820dd0aaf84e5d793882a45d6e234c291115b59c8abb2011083dad5a50f0d62ff7ff0f9c52d25e43c6b326f99b4e9d9286ebb1ec1d0', 'Manager'),
  (N'client1@aifreelance.com', '7b4f8c993c526bbb25290ca807e829ba:8d75d73f119561c70c73db7bfd0b2296c70dbede11f3bab57c5d85dfd09505c0f4af5ae805f79b113c8f86f2d3c975fd1cf770440b03e6ff05774448902396fe', 'Client'),
  (N'client2@aifreelance.com', 'a9598c67e6807121363d04c4811a653c:087631d347f2397bff4ca6db88c7c782fe6c949f433854c0371df44a43be406f0323b2c36656c4fb120bdebe9cf5e2395f5c04c51e2e4bcec7c9ec394548f71b', 'Client'),
  (N'client3@aifreelance.com', 'a619dd7c8a77d2addeefd3585abd7885:c9f862595613b47348acd6c6bed74db4d64b68c7da9aaf657f9a3f20ef6ad8703b52ce57acbbc1d15728f436a6e0426d0671884d518df891d56444751fc9dad5', 'Client'),
  (N'client4@aifreelance.com', '1e0168d6de53acf64c51457cdcc0d769:45b330d6dcc08bb02b6713de4f1e0962088a9188abc808619f24f160991a76795f9c940cd1a9789f68575a104c78d3c067da8cbc41f72d76db24d7a0dd918932', 'Client'),
  (N'client5@aifreelance.com', 'c3394fd4d7616884458ae301002e9504:a91049b7724409aa123f852467404a08661769fa74d6953315446924c4bf4e1ab2110c2923127a8f6b252529c899d6e3ec632650c64b413972c0f31e66089a78', 'Client'),
  (N'client6@aifreelance.com', 'b7b7a2b4dc8edbcb700cba40ed9dd6f3:9cbea3263e0869e56afd1030ea86d6acda3c83bbf75ac31612be1a318ebce81d7dea232a230f3293a4bb92b127eba583c6e6b6e147100719f532c1f1d526c7ca', 'Client'),
  (N'client7@aifreelance.com', 'd7f4ee02d2a06ca5648fd7719a9b84cc:673c3cfbd401fd434ab5908aa5672dc9eb5c478361badcf7ae09096557d0eadff4feabbbdb69e9e2482142600c6e50b7a1d9184c7e097d4d98ac18b1a8157ca6', 'Client'),
  (N'client8@aifreelance.com', '94545e2544b7d970384b7c84961e1e96:55b2d8f29ed91f6b646a6950507b63d2dd009fd05dcafc9a9fd091876ab9698262bf1deb5cd90b117475c1c0c8e25690f6fc7da43dff5ee40fd32a6f8a430fe6', 'Client'),
  (N'client9@aifreelance.com', '08f94f12098ce52cfcdaa3b4b46dfe33:9de50adcdbdaa602597ab2fdd0bd48b508d061e35ea203418063770c7d4c0f77abbdde82e8799efbdf3a5b1427ab2c9eeace29b19bbdd9f4a8983e8722df35a0', 'Client'),
  (N'client10@aifreelance.com', '43c244844a17e7bca160db0e8e26f394:f502b9e59871c7ca2f419ae925133417d271eebbd7ba11d00751509d7e6da1666563676eb1dc8634cef78ca2e3ccdc9be9f3470a22c2ec190727957eb3491df7', 'Client'),
  (N'freelancer1@aifreelance.com', 'c3f6d291f91422043ce7aa48963cdb22:0d207b259d8a4a8346ca4b2e039051a5716b67d1f98fed8014f0e4d56e4cbce746ac748749c4242ebe56914c58b54907e28b25d966d5ad74247560c4a1c0b309', 'Freelancer'),
  (N'freelancer2@aifreelance.com', '1df53403afe651c46e7d04d6eddba1ec:0f4bf9216610b49e9f58ad7f91c0c11612210037692a070153a9eb24c8f69f8790c47272cf5554e50858a6efb9344fdd43a15f19d37886a478d6ab05c7e52b74', 'Freelancer'),
  (N'freelancer3@aifreelance.com', '4beada422dc8c90a7d4c0cd92b7dcd11:43b8f383827a4622e96ebf49777ac67928fbf2d882600a914329c9a4e6d85cb7be691384eec7fae2c811d55378bf7209fb9e722b963562de365459a428095244', 'Freelancer'),
  (N'freelancer4@aifreelance.com', '6e3bd6853e97e36296056d55674c12a8:bdffb9b7da88039a33e43c21d6cc4f4fded9bedf3ebc989c37b1a2ed39f1bc0f7abcba2275a2a6a239472ee3a0522fe04c56c836ea886f262c4b83171715ac59', 'Freelancer'),
  (N'freelancer5@aifreelance.com', '7cd613bfda684054f67dc813481bb36e:2a498ec854b4bf7f92de68a9cca0fbf962ec62e797a009021333a5478caebe7759f630cf7bf20af2c3d13c9ea9323cf15018445d45af16107f02cc515e7dafa7', 'Freelancer'),
  (N'freelancer6@aifreelance.com', '3c7d272693fa66d3ecb55c7a38aac7f0:a88a2d92078b2c1546ac64f3f958cc4eb0e3529e59c0a800189aba45793646a84ca651924423c46647b730c554e80299c1f3e072062acb3525b2440df9c621af', 'Freelancer'),
  (N'freelancer7@aifreelance.com', '8990a2a186f272ed52e23a55c0d43b06:f8a4b0f0e7dd24f900ed89b781cb6318e6080b62c677f9efdce2b2740ea2ac422724d4f59b9b63c9cb65b3a43992cf60963d503c6d629fceaa2b3be9320a811e', 'Freelancer'),
  (N'freelancer8@aifreelance.com', 'bcf7c377e2c0edbb3925ba9913c43da2:4de9cee64b36e39b72e31d3e179d4558cc3a373d0f61ac5b7fac24d7d32b6ffbfdc39c828911cd0350938eab810ca13da1856344d2aed83b6ab3b112c8c1d87c', 'Freelancer'),
  (N'freelancer9@aifreelance.com', '3e053eb0bc8f61f0b67fd7cec34ca497:ede9c5ad0c7b3f0173e2865e77e8554e13004399f17a0abd84d57604e91a06517476ac584020b8c45a7740f808ee4148e4cc9c48e8ef5b1307043d00257d3124', 'Freelancer'),
  (N'freelancer10@aifreelance.com', '6aac83464725e1466285afc688a70d31:09465bd5f08a0668235a8d5f6f4b37030c1bdb25c16ee1aaa9551a19f72f7d22d38ad8199b8108d5dcbd91cccc58dedbd71a6a60301084070d14829883e5533c', 'Freelancer'),
  (N'freelancer11@aifreelance.com', 'e3db3baee008cd27961fa1674302bfd8:fd143aa3e9390dadc76bb7dbea32152339c3130b8308550a2079dececdc5eabb0f6d2e8dcf00ed0523a51106b92117b3d28c320ed1d1ff3ca3fdded6b49c6bab', 'Freelancer'),
  (N'freelancer12@aifreelance.com', 'c46e63ea61ed9123b936d09efaf0e1b3:8c1a9de4020449ce3b395b7be51e1d038db799390ddc85451710bc785653bae333fe943ba612ec554b6a07e02a566f1fa3aff298129d286a9242a8fd75440a11', 'Freelancer');
GO

INSERT INTO Freelancer (UserID, FullName, Country, HourlyRate, ExperienceYears, Bio) VALUES
  (13, N'Anika Rao', N'India', 55, 8, N'NLP researcher building production language models.'),
  (14, N'Marco Bianchi', N'Italy', 60, 7, N'Computer vision engineer for industrial inspection.'),
  (15, N'Chamara Jayasinghe', N'Sri Lanka', 35, 5, N'Machine learning engineer focused on forecasting and churn.'),
  (16, N'Elena Petrova', N'Germany', 75, 6, N'LLM and generative AI specialist.'),
  (17, N'Sophie Laurent', N'France', 50, 6, N'Data analyst delivering BI dashboards and forecasts.'),
  (18, N'Kenji Tanaka', N'Japan', 80, 10, N'Deep learning expert in medical imaging.'),
  (19, N'Fatima Zahra', N'Morocco', 45, 4, N'Speech recognition and audio AI developer.'),
  (20, N'Liam OConnor', N'Ireland', 65, 9, N'MLOps engineer for scalable ML pipelines.'),
  (21, N'Nadeesha Wickrama', N'Sri Lanka', 30, 3, N'Junior NLP developer.'),
  (22, N'Carlos Mendes', N'Brazil', 40, 4, N'Computer vision developer.'),
  (23, N'Aisha Khan', N'Pakistan', 38, 5, N'Generative AI developer and prompt engineer.'),
  (24, N'Tobias Mueller', N'Germany', 70, 8, N'Deep learning and reinforcement learning researcher.');
GO

INSERT INTO Client (UserID, OrganizationName, ContactName, Country, Industry) VALUES
  (3, N'NovaRetail Ltd', N'Amanda Perera', N'Sri Lanka', N'Retail'),
  (4, N'Orion Manufacturing', N'David Clarke', N'United Kingdom', N'Manufacturing'),
  (5, N'BlueWave Telecom', N'Priya Nair', N'India', N'Telecom'),
  (6, N'Lexington Legal LLP', N'James Carter', N'USA', N'Legal'),
  (7, N'GreenLeaf Foods', N'Nimal Fernando', N'Sri Lanka', N'Food and Beverage'),
  (8, N'MediCore Health', N'Sarah Ahmed', N'UAE', N'Healthcare'),
  (9, N'Spark Marketing Agency', N'Tom Williams', N'United Kingdom', N'Marketing'),
  (10, N'CallPoint Services', N'Kasun Silva', N'Sri Lanka', N'BPO'),
  (11, N'FinEdge Bank', N'Laura Gomez', N'Spain', N'Finance'),
  (12, N'EduSmart Academy', N'Ravi Kumar', N'India', N'Education');
GO

INSERT INTO SkillCategory (CategoryName, Description) VALUES
  (N'Machine Learning', N'Supervised and unsupervised learning'),
  (N'Deep Learning', N'Neural network architectures'),
  (N'Natural Language Processing', N'Text and language understanding'),
  (N'Computer Vision', N'Image and video analysis'),
  (N'Generative AI', N'LLMs and content generation'),
  (N'Data Analytics', N'BI, reporting and forecasting'),
  (N'MLOps', N'Deployment and monitoring of ML systems'),
  (N'AI Ethics and Governance', N'Bias, fairness and compliance'),
  (N'Reinforcement Learning', N'Agents and decision making'),
  (N'Speech and Audio AI', N'Speech recognition and synthesis');
GO

INSERT INTO AISkill (SkillName, CategoryID) VALUES
  (N'Scikit-learn', 1),
  (N'XGBoost', 1),
  (N'Python', 1),
  (N'TensorFlow', 2),
  (N'PyTorch', 2),
  (N'CNN Architectures', 2),
  (N'BERT Fine-tuning', 3),
  (N'spaCy', 3),
  (N'OpenCV', 4),
  (N'YOLO Object Detection', 4),
  (N'Prompt Engineering', 5),
  (N'LLM Fine-tuning', 5),
  (N'RAG Pipelines', 5),
  (N'Power BI', 6),
  (N'SQL Analytics', 6),
  (N'Docker and Kubernetes', 7),
  (N'CI/CD for ML', 7),
  (N'Whisper ASR', 10),
  (N'Reinforcement Learning', 9),
  (N'Model Bias Auditing', 8);
GO

INSERT INTO FreelancerSkill (FreelancerID, SkillID, ProficiencyLevel, YearsExperience) VALUES
  (1, 7, 'Expert', 6),
  (1, 8, 'Advanced', 5),
  (1, 3, 'Advanced', 7),
  (1, 11, 'Intermediate', 2),
  (2, 9, 'Expert', 7),
  (2, 10, 'Expert', 5),
  (2, 6, 'Advanced', 5),
  (2, 5, 'Advanced', 4),
  (3, 1, 'Advanced', 5),
  (3, 2, 'Advanced', 4),
  (3, 3, 'Expert', 5),
  (3, 15, 'Intermediate', 3),
  (4, 11, 'Expert', 4),
  (4, 12, 'Expert', 3),
  (4, 13, 'Advanced', 2),
  (4, 5, 'Advanced', 5),
  (5, 14, 'Expert', 6),
  (5, 15, 'Expert', 6),
  (5, 3, 'Intermediate', 3),
  (5, 1, 'Intermediate', 2),
  (6, 4, 'Expert', 9),
  (6, 5, 'Expert', 8),
  (6, 6, 'Expert', 8),
  (6, 9, 'Advanced', 5),
  (7, 18, 'Advanced', 3),
  (7, 5, 'Intermediate', 3),
  (7, 3, 'Advanced', 4),
  (8, 16, 'Expert', 8),
  (8, 17, 'Expert', 7),
  (8, 3, 'Advanced', 8),
  (9, 7, 'Intermediate', 2),
  (9, 8, 'Intermediate', 2),
  (9, 3, 'Intermediate', 3),
  (10, 9, 'Advanced', 4),
  (10, 10, 'Intermediate', 2),
  (10, 4, 'Intermediate', 3),
  (11, 11, 'Advanced', 3),
  (11, 12, 'Intermediate', 2),
  (11, 13, 'Intermediate', 1),
  (12, 19, 'Expert', 6),
  (12, 5, 'Expert', 8),
  (12, 20, 'Advanced', 3),
  (12, 4, 'Advanced', 6);
GO

INSERT INTO AIService (CategoryID, ServiceName, Description, BaseRate) VALUES
  (1, N'Predictive Model Development', N'Custom supervised ML model', 1500),
  (2, N'Deep Neural Network Design', N'Architecture design and training', 2500),
  (3, N'Chatbot Development', N'Conversational AI assistant', 2000),
  (3, N'Text Classification and Sentiment Analysis', N'Classify and score text', 1200),
  (4, N'Image Classification System', N'Train and deploy image classifiers', 2200),
  (4, N'Object Detection Solution', N'Detect objects in images and video', 3000),
  (5, N'LLM Fine-tuning', N'Adapt a language model to your domain', 3500),
  (5, N'RAG Assistant Development', N'Retrieval-augmented assistant over your documents', 3200),
  (6, N'BI Dashboard and Forecasting', N'Dashboards and sales forecasting', 1000),
  (7, N'MLOps Pipeline Setup', N'CI/CD and monitoring for ML', 2800),
  (10, N'Speech Transcription System', N'Speech-to-text for calls and meetings', 2400),
  (8, N'AI Bias and Compliance Audit', N'Fairness and regulatory review', 1800);
GO

