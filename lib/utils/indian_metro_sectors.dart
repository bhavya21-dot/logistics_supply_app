// lib/utils/indian_metro_sectors.dart

class IndianMetroSectors {
  // Enhanced metro sectors with important landmarks
  static const Map<String, Map<String, Map<String, dynamic>>> _metroSectorsWithLandmarks = {
    'Mumbai': {
      'Andheri': {
        'landmarks': ['SEEPZ', 'Andheri Sports Complex', 'Infiniti Mall', 'Lokhandwala Complex', 'Andheri Metro Station', 'DN Nagar Metro Station'],
        'description': 'Major commercial and residential hub'
      },
      'Bandra': {
        'landmarks': ['Bandra-Worli Sea Link', 'Bandstand Promenade', 'Mount Mary Church', 'Linking Road', 'Bandra Railway Station', 'Elco Market'],
        'description': 'Prime residential and commercial area'
      },
      'Borivali': {
        'landmarks': ['Sanjay Gandhi National Park', 'Borivali National Park', 'Mandpeshwar Caves', 'Borivali Railway Station', 'Growels 101 Mall', 'Shree Siddhivinayak Temple'],
        'description': 'Suburban area with natural attractions'
      },
      'Colaba': {
        'landmarks': ['Gateway of India', 'Taj Mahal Palace Hotel', 'Colaba Causeway', 'Regal Cinema', 'Prince of Wales Museum', 'Yacht Club'],
        'description': 'Historic tourist and business district'
      },
      'Dadar': {
        'landmarks': ['Dadar Railway Station', 'Shivaji Park', 'Siddhivinayak Temple', 'Hindmata Cinema', 'Portuguese Church', 'Chaitya Bhoomi'],
        'description': 'Central railway junction and cultural hub'
      },
      'Fort': {
        'landmarks': ['Bombay Stock Exchange', 'Flora Fountain', 'High Court', 'Reserve Bank of India', 'Chhatrapati Shivaji Terminus', 'St. Thomas Cathedral'],
        'description': 'Financial and administrative center'
      },
      'Goregaon': {
        'landmarks': ['Film City', 'Mindspace IT Park', 'Oberoi Mall', 'Aarey Colony', 'Goregaon Railway Station', 'Inorbit Mall Malad'],
        'description': 'Entertainment and IT hub'
      },
      'Juhu': {
        'landmarks': ['Juhu Beach', 'ISKCON Temple', 'JW Marriott', 'Juhu Aerodrome', 'Prithvi Theatre', 'Juhu Chowpatty'],
        'description': 'Beach resort area and celebrity residences'
      },
      'Kandivali': {
        'landmarks': ['Thakur Village', 'Growels Mall', 'Kandivali Sports Club', 'Kandivali Railway Station', 'Mahavir Nagar', 'Poisar River'],
        'description': 'Rapidly developing suburban area'
      },
      'Lower Parel': {
        'landmarks': ['Phoenix Mills', 'High Street Phoenix', 'Palladium Mall', 'One World Center', 'Lower Parel Railway Station', 'Kamala Mills'],
        'description': 'Premium shopping and business district'
      },
      'Malad': {
        'landmarks': ['Inorbit Mall', 'Mindspace Malad', 'Malad Creek', 'Malad Railway Station', 'Infiniti Mall Malad', 'Akurli Road'],
        'description': 'Commercial and residential hub'
      },
      'Marine Drive': {
        'landmarks': ['Queens Necklace', 'Nariman Point', 'Chowpatty Beach', 'Walkeshwar Temple', 'Hanging Gardens', 'Malabar Hill'],
        'description': 'Iconic waterfront promenade'
      },
      'Mulund': {
        'landmarks': ['Mulund Sports Complex', 'R Mall', 'Mulund Railway Station', 'Johnson & Johnson Campus', 'Mulund Garden', 'Nirmal Lifestyle'],
        'description': 'Well-planned residential suburb'
      },
      'Nariman Point': {
        'landmarks': ['World Trade Center', 'Air India Building', 'Oberoi Hotel', 'Mantralaya', 'Vidhan Bhavan', 'Express Towers'],
        'description': 'Premier business district'
      },
      'Powai': {
        'landmarks': ['IIT Bombay', 'Powai Lake', 'Hiranandani Gardens', 'Galleria Mall', 'Rodas Hotel', 'Renaissance Hotel'],
        'description': 'Educational and IT hub'
      },
      'Santa Cruz': {
        'landmarks': ['Mumbai Airport', 'Domestic Terminal', 'International Terminal T2', 'Kalina University', 'Santa Cruz Railway Station', 'Santacruz Electronics Market'],
        'description': 'Airport area and transport hub'
      },
      'Thane': {
        'landmarks': ['Upvan Lake', 'Korum Mall', 'Thane Railway Station', 'Tikuji-ni-Wadi', 'Viviana Mall', 'Gadkari Rangayatan'],
        'description': 'Major satellite city'
      },
      'Versova': {
        'landmarks': ['Versova Beach', 'Versova Metro Station', 'Versova Jetty', 'Seven Bungalows', 'Versova Village', 'Andheri Sports Complex'],
        'description': 'Coastal suburb with fishing village'
      },
      'Vikhroli': {
        'landmarks': ['Godrej Hills', 'R City Mall', 'Kannamwar Nagar', 'Vikhroli Railway Station', 'Godrej Memorial Hospital', 'Powai Lake nearby'],
        'description': 'Industrial and residential area'
      },
      'Worli': {
        'landmarks': ['Worli Sea Face', 'UBS Building', 'Atria Mall', 'Nehru Planetarium', 'Worli Fort', 'Bandra-Worli Sea Link'],
        'description': 'Upscale residential and business area'
      },
    },
    'Delhi': {
      'Connaught Place': {
        'landmarks': ['Central Park', 'Palika Bazaar', 'Regal Building', 'Janpath', 'Rajiv Chowk Metro', 'Agrasen ki Baoli'],
        'description': 'Historic commercial and business center'
      },
      'Karol Bagh': {
        'landmarks': ['Karol Bagh Market', 'Jhandewalan Temple', 'Gaffar Market', 'Karol Bagh Metro Station', 'Ajmal Khan Road', 'Arya Samaj Mandir'],
        'description': 'Major shopping and commercial area'
      },
      'Lajpat Nagar': {
        'landmarks': ['Lajpat Nagar Central Market', 'Amar Colony Market', 'AIIMS', 'Lajpat Nagar Metro Station', 'Moolchand Hospital', 'Govind Puri'],
        'description': 'Popular shopping destination'
      },
      'Noida': {
        'landmarks': ['DLF Mall of India', 'Sector 18 Market', 'Worlds of Wonder', 'IT Park', 'Botanical Garden Metro', 'Great India Place'],
        'description': 'Planned satellite city and IT hub'
      },
      'Gurgaon': {
        'landmarks': ['Cyber Hub', 'Ambience Mall', 'Kingdom of Dreams', 'Golf Course Road', 'DLF Cyber City', 'MGF Metropolitan Mall'],
        'description': 'Millennium city and corporate hub'
      },
      'Faridabad': {
        'landmarks': ['Crown Plaza', 'Omaxe Mall', 'Town Park', 'Faridabad Railway Station', 'Surajkund', 'SRS Mall'],
        'description': 'Industrial city and NCR satellite'
      },
      'Ghaziabad': {
        'landmarks': ['Shipra Mall', 'Vaishali Metro Station', 'Indirapuram'],
        'description': 'Industrial and residential hub'
      },
      'Greater Noida': {
        'landmarks': ['India Expo Mart', 'Gautam Buddha University', 'Pari Chowk'],
        'description': 'Planned city with educational institutions'
      },
      'Rohini': {
        'landmarks': ['Select City Walk', 'Rohini Courts', 'Adventure Island'],
        'description': 'Planned residential sector'
      },
      'Dwarka': {
        'landmarks': ['IGI Airport', 'Dwarka Sector 21 Metro', 'Pacific Mall'],
        'description': 'Planned sub-city near airport'
      },
      'Vasant Kunj': {
        'landmarks': ['Ambience Mall', 'DLF Malls', 'JNU Campus'],
        'description': 'Upscale residential area'
      },
      'Saket': {
        'landmarks': ['Select City Walk', 'Saket District Center', 'Lotus Temple nearby'],
        'description': 'Premium shopping and residential area'
      },
      'Nehru Place': {
        'landmarks': ['Nehru Place IT Market', 'Lotus Temple', 'Kalkaji Temple'],
        'description': 'IT and electronics hub'
      },
      'Pitampura': {
        'landmarks': ['TDI Mall', 'Pitampura TV Tower', 'Netaji Subhash Place'],
        'description': 'Residential and commercial area'
      },
      'Janakpuri': {
        'landmarks': ['Unity One Mall', 'Janakpuri District Center', 'Janakpuri West Metro'],
        'description': 'Planned residential area'
      },
      'Laxmi Nagar': {
        'landmarks': ['Laxmi Nagar Metro Station', 'Gandhi Nagar Market'],
        'description': 'Commercial and residential hub'
      },
      'Mayur Vihar': {
        'landmarks': ['Mayur Vihar Metro Station', 'Akshardham Temple nearby'],
        'description': 'Residential area near Yamuna'
      },
      'Preet Vihar': {
        'landmarks': ['Preet Vihar Metro Station', 'V3S Mall'],
        'description': 'Residential and commercial area'
      },
      'Shahdara': {
        'landmarks': ['Shahdara Metro Station', 'Gandhi Nagar'],
        'description': 'Historic area and transport hub'
      },
      'Tilak Nagar': {
        'landmarks': ['Tilak Nagar Metro Station', 'West Delhi shopping area'],
        'description': 'Residential and commercial locality'
      },
    },
    'Bengaluru': {
      'Whitefield': {
        'landmarks': ['ITPL', 'Phoenix MarketCity', 'VR Bengaluru', 'Embassy Tech Village'],
        'description': 'Major IT corridor and tech hub'
      },
      'Electronic City': {
        'landmarks': ['Infosys Campus', 'Electronics City Metro', 'TCS Campus'],
        'description': 'IT capital of India'
      },
      'Koramangala': {
        'landmarks': ['Forum Mall', 'Sony World Junction', 'Jyoti Nivas College'],
        'description': 'Startup hub and nightlife center'
      },
      'Indiranagar': {
        'landmarks': ['100 Feet Road', 'CMH Road', 'Chinnaswamy Stadium nearby'],
        'description': 'Vibrant commercial and residential area'
      },
      'HSR Layout': {
        'landmarks': ['HSR BDA Complex', 'Central Mall', '27th Main Road'],
        'description': 'Well-planned residential layout'
      },
      'BTM Layout': {
        'landmarks': ['BTM Layout Bus Stand', 'Madiwala Lake', 'Silk Board Junction'],
        'description': 'Residential and commercial hub'
      },
      'Jayanagar': {
        'landmarks': ['Jayanagar Shopping Complex', 'Ragigudda Temple', 'Jayanagar 4th Block'],
        'description': 'Traditional residential area'
      },
      'Marathahalli': {
        'landmarks': ['Marathahalli Bridge', 'Brookefields Mall', 'AECS Layout'],
        'description': 'IT corridor and commercial area'
      },
      'Sarjapur Road': {
        'landmarks': ['Wipro Campus', 'Innovative Multiplex', 'HSR Layout nearby'],
        'description': 'Growing IT and residential corridor'
      },
      'Bannerghatta Road': {
        'landmarks': ['Bannerghatta National Park', 'IIM Bangalore', 'Arekere Lake'],
        'description': 'Educational and natural attractions'
      },
      'Hebbal': {
        'landmarks': ['Hebbal Lake', 'Manyata Tech Park', 'Hebbal Flyover'],
        'description': 'IT hub with natural attractions'
      },
      'Yelahanka': {
        'landmarks': ['Kempegowda International Airport nearby', 'Yelahanka Lake'],
        'description': 'Rapidly developing area near airport'
      },
      'JP Nagar': {
        'landmarks': ['JP Nagar Metro Station', 'Total Mall', 'Puttenahalli Lake'],
        'description': 'Well-established residential area'
      },
      'Rajajinagar': {
        'landmarks': ['Orion Mall', 'Rajajinagar Metro Station', 'Malleswaram nearby'],
        'description': 'Commercial and residential hub'
      },
      'Malleshwaram': {
        'landmarks': ['Malleshwaram Circle', 'Indian Institute of Science nearby', 'Sampige Road'],
        'description': 'Traditional Brahmin locality'
      },
      'Basavanagudi': {
        'landmarks': ['Bull Temple', 'Dodda Ganesha Temple', 'Gandhi Bazaar'],
        'description': 'Historic area with temples'
      },
      'Commercial Street': {
        'landmarks': ['Commercial Street Shopping', 'Shivaji Nagar', 'Unity Building'],
        'description': 'Major shopping destination'
      },
      'MG Road': {
        'landmarks': ['MG Road Metro Station', 'Trinity Circle', 'St. Marks Cathedral'],
        'description': 'Central business district'
      },
      'Brigade Road': {
        'landmarks': ['Brigade Road Shopping', 'Cauvery Handicrafts', 'Commercial Street nearby'],
        'description': 'Shopping and entertainment hub'
      },
      'Richmond Town': {
        'landmarks': ['Richmond Circle', 'St. Josephs College', 'Mayo Hall'],
        'description': 'Educational and residential area'
      },
    },
    'Kolkata': {
      'Park Street': {
        'landmarks': ['Park Street Cemetery', 'New Market', 'Flurys Restaurant', 'Someplace Else', 'Oxford Book Store', 'Mocambo Restaurant'],
        'description': 'Entertainment and dining hub'
      },
      'Salt Lake City': {
        'landmarks': ['Sector V IT Hub', 'Central Park', 'City Centre Mall', 'Webel IT Park', 'Karunamoyee'],
        'description': 'Planned satellite city and IT hub'
      },
      'New Town': {
        'landmarks': ['New Town Action Area', 'Eco Park', 'Biswa Bangla Gate', 'Rabindra Tirtha', 'New Town Bus Terminus'],
        'description': 'Modern planned township'
      },
      'Howrah': {
        'landmarks': ['Howrah Bridge', 'Howrah Railway Station', 'Belur Math', 'Dakshineswar Kali Temple', 'Howrah Maidan'],
        'description': 'Major railway junction and industrial area'
      },
      'Ballygunge': {
        'landmarks': ['Ballygunge Circular Railway Station', 'Triangular Park', 'Quest Mall', 'Rabindra Sarobar Metro', 'Science City'],
        'description': 'Upscale residential area'
      },
      'Alipore': {
        'landmarks': ['Alipore Zoo', 'National Library', 'Belvedere Estate', 'Alipore Museum', 'Horticultural Gardens'],
        'description': 'Historic upscale residential area'
      },
      'Tollygunge': {
        'landmarks': ['Tollywood Studios', 'Tollygunge Club', 'Rabindra Sarobar', 'Technicians Studio', 'Tollygunge Metro'],
        'description': 'Film industry hub'
      },
      'Jadavpur': {
        'landmarks': ['Jadavpur University', 'Jadavpur Railway Station', '8B Bus Stand', 'Jadavpur Police Station', 'Lake Market'],
        'description': 'Educational and residential area'
      },
      'Rajarhat': {
        'landmarks': ['Netaji Subhash Chandra Bose International Airport', 'IT Sector V', 'Rajarhat Chowmatha', 'VIP Road', 'Airport Gate'],
        'description': 'IT hub near airport'
      },
      'Dum Dum': {
        'landmarks': ['Netaji Subhash Chandra Bose Airport', 'Dum Dum Cantonment', 'Dum Dum Metro', 'Jessore Road', 'Airport Metro'],
        'description': 'Airport area and cantonment'
      },
      'Barasat': {
        'landmarks': ['Barasat Railway Station', 'Chintamani Kar Bird Sanctuary', 'Barasat Government College', 'Barasat Municipality', 'Taki Road'],
        'description': 'Satellite town and transport hub'
      },
      'Garia': {
        'landmarks': ['Garia Railway Station', 'Garia More', 'Ramakrishna Mission', 'Garia Hat', 'Baishnabghata'],
        'description': 'Residential and commercial area'
      },
      'Behala': {
        'landmarks': ['Behala Chowrasta', 'Behala Flying Club', 'Taratala', 'Parnasree', 'Thakurpukur'],
        'description': 'Residential suburb'
      },
      'Kasba': {
        'landmarks': ['Kasba Golpark', 'Acropolis Mall', 'East Kolkata Wetlands nearby', 'Ruby Hospital', 'EM Bypass'],
        'description': 'Residential and commercial area'
      },
      'Gariahat': {
        'landmarks': ['Gariahat Market', 'Dhakuria Lake', 'Triangular Park', 'Deshapriya Park', 'Golpark'],
        'description': 'Shopping and commercial hub'
      },
      'Esplanade': {
        'landmarks': ['Raj Bhavan', 'St. Pauls Cathedral', 'Maidan', 'Writers Building', 'General Post Office'],
        'description': 'Historic administrative center'
      },
      'Sealdah': {
        'landmarks': ['Sealdah Railway Station', 'College Street nearby', 'Shyama Charan College', 'Sealdah Court', 'Central Avenue'],
        'description': 'Major railway terminal'
      },
      'Shyambazar': {
        'landmarks': ['Shyambazar Metro Station', 'Kumartuli', 'College Street', 'Shyama Charan College', 'Shyambazar Five Point'],
        'description': 'Cultural and educational area'
      },
      'Ultadanga': {
        'landmarks': ['Ultadanga Metro Station', 'Salt Lake nearby', 'VIP Road', 'Ultadanga Main Road', 'Bidhannagar'],
        'description': 'Residential and transport hub'
      },
      'Belghoria': {
        'landmarks': ['Belghoria Expressway', 'VIP Road', 'Airport nearby', 'Belghoria Municipality', 'Teghari'],
        'description': 'Industrial and residential area'
      },
    },
    'Chennai': {
      'T. Nagar': {
        'landmarks': ['Ranganathan Street', 'Pondy Bazaar', 'Panagal Park', 'Mambalam Railway Station', 'T Nagar Bus Terminus'],
        'description': 'Major shopping destination'
      },
      'Anna Nagar': {
        'landmarks': ['Anna Nagar Tower Park', 'Shanthi Colony', 'Anna Arivalayam', 'Anna Nagar Metro', 'Roundtana'],
        'description': 'Well-planned residential area'
      },
      'Adyar': {
        'landmarks': ['Theosophical Society', 'Adyar River', 'Cancer Institute', 'Adyar Bridge', 'Kalakshetra'],
        'description': 'Upscale residential and institutional area'
      },
      'Velachery': {
        'landmarks': ['Phoenix MarketCity', 'Velachery Railway Station', 'Raj Bhavan nearby', 'Velachery Main Road', 'Taramani'],
        'description': 'IT corridor and shopping hub'
      },
      'OMR (Old Mahabalipuram Road)': {
        'landmarks': ['IT Corridor', 'Tidel Park', 'Sholinganallur', 'SRA', 'DLF IT Park', 'Siruseri IT Park'],
        'description': 'Major IT and software hub'
      },
      'Porur': {
        'landmarks': ['Porur Lake', 'YMCA Nandanam nearby', 'Ramachandra Hospital', 'Porur Junction', 'Mount Poonamallee Road'],
        'description': 'Growing residential and IT area'
      },
      'Tambaram': {
        'landmarks': ['Tambaram Railway Station', 'Tambaram Air Force Station', 'Tambaram Sanatorium', 'GST Road', 'Chrompet nearby'],
        'description': 'Satellite town and transport hub'
      },
      'Chrompet': {
        'landmarks': ['Chrompet Railway Station', 'St. Thomas Mount nearby', 'GST Road', 'Pallavaram', 'Airport Road'],
        'description': 'Residential and industrial area'
      },
      'Guindy': {
        'landmarks': ['Guindy National Park', 'IIT Madras', 'Guindy Railway Station', 'CLRI', 'Raj Bhavan'],
        'description': 'Educational and natural attractions'
      },
      'Nungambakkam': {
        'landmarks': ['Nungambakkam High Road', 'Chetpet Lake', 'US Consulate', 'Sterling Road', 'Khader Nawaz Khan Road'],
        'description': 'Commercial and residential hub'
      },
      'Mylapore': {
        'landmarks': ['Kapaleeshwarar Temple', 'San Thome Cathedral', 'Luz Corner', 'Mylapore Tank', 'R K Mutt'],
        'description': 'Cultural and religious center'
      },
      'Alwarpet': {
        'landmarks': ['Alwarpet Signal', 'TTK Road', 'Music Academy nearby', 'Teynampet', 'CP Ramaswamy Road'],
        'description': 'Upscale residential area'
      },
      'Egmore': {
        'landmarks': ['Chennai Egmore Railway Station', 'Government Museum', 'Connemara Public Library', 'Egmore Metro', 'Pantheon Road'],
        'description': 'Railway terminal and cultural hub'
      },
      'Kilpauk': {
        'landmarks': ['Kilpauk Medical College', 'Government General Hospital', 'Stanley Medical College', 'Kilpauk Water Works', 'Poonamallee High Road'],
        'description': 'Medical and educational hub'
      },
      'Royapettah': {
        'landmarks': ['Royapettah Railway Station', 'Thousand Lights Mosque', 'Anna Salai', 'Loyola College nearby', 'Royapettah High Road'],
        'description': 'Historic residential area'
      },
      'Triplicane': {
        'landmarks': ['Parthasarathy Temple', 'Triplicane High Road', 'Ice House', 'Wallajah Road', 'Chepauk Stadium nearby'],
        'description': 'Historic and cultural area'
      },
      'Kodambakkam': {
        'landmarks': ['Kodambakkam Railway Station', 'AVM Studios', 'Kollywood Hub', 'Prasad Labs', 'Kodambakkam High Road'],
        'description': 'Film industry center'
      },
      'Vadapalani': {
        'landmarks': ['Vadapalani Andavar Temple', 'Vadapalani Metro Station', 'Vadapalani Bus Depot', 'Arcot Road', 'C.M.D.A. Tower'],
        'description': 'Religious and commercial center'
      },
      'Ashok Nagar': {
        'landmarks': ['Ashok Nagar Metro Station', 'Ashok Pillar', 'Ashok Nagar Main Road', 'Arcot Road', 'Vadapalani nearby'],
        'description': 'Residential and commercial area'
      },
      'Besant Nagar': {
        'landmarks': ['Elliot Beach', 'Besant Nagar Beach', 'Theosophical Society nearby', 'Besant Nagar Bus Depot', 'Adyar Seaface'],
        'description': 'Beach area and residential locality'
      },
    },
    'Hyderabad': {
      'HITEC City': {
        'landmarks': ['Cyberabad', 'DLF Cyber City', 'Mindspace', 'Microsoft Campus', 'Raheja Mindspace', 'Cyber Towers'],
        'description': 'Premier IT and financial district'
      },
      'Gachibowli': {
        'landmarks': ['ISB Campus', 'Gachibowli Stadium', 'Financial District', 'Nanakramguda', 'T-Hub', 'Hitex'],
        'description': 'IT hub and educational center'
      },
      'Madhapur': {
        'landmarks': ['IKEA Hyderabad', 'Inorbit Mall', 'Raheja Mindspace', 'Ayyappa Society', 'Madhapur Main Road', 'Image Hospital'],
        'description': 'IT corridor and shopping destination'
      },
      'Jubilee Hills': {
        'landmarks': ['Road No. 36', 'KBR National Park', 'Jubilee Hills Club', 'Film Nagar', 'Banjara Hills nearby', 'Yousufguda'],
        'description': 'Upscale residential area'
      },
      'Banjara Hills': {
        'landmarks': ['Road No. 1', 'GVK One Mall', 'KBR Park', 'Banjara Hills Club', 'Film Nagar', 'Central Library'],
        'description': 'Premium residential and commercial area'
      },
      'Kondapur': {
        'landmarks': ['Botanical Garden', 'Kondapur Railway Station', 'BHEL Township', 'Kothaguda', 'Gachibowli nearby', 'Miyapur Road'],
        'description': 'IT hub and residential area'
      },
      'Miyapur': {
         'landmarks': ['Miyapur Metro Station', 'JNTU Campus', 'Lingampally', 'Bachupally', 'Nizampet', 'Miyapur X Roads'],
        'description': 'Educational and residential hub'
      },
      'Secunderabad': {
        'landmarks': ['Secunderabad Railway Station', 'Parade Grounds', 'Clock Tower', 'Trimulgherry', 'Cantonment', 'Tank Bund'],
        'description': 'Twin city and major railway junction'
      },
      'Begumpet': {
        'landmarks': ['Begumpet Airport', 'Lifestyle Building', 'Greenlands', 'Vengalrao Nagar', 'Prakash Nagar', 'Ameerpet nearby'],
        'description': 'Airport area and commercial hub'
      },
      'Ameerpet': {
        'landmarks': ['Ameerpet Metro Station', 'SR Nagar', 'Computer Training Hub', 'Mythrivanam', 'Erragadda', 'Punjagutta nearby'],
        'description': 'Educational and training center'
      },
      'Kukatpally': {
        'landmarks': ['Kukatpally Housing Board', 'KPHB Colony', 'Kukatpally Metro', 'Moosapet', 'Balanagar', 'JNTU'],
        'description': 'Large residential township'
      },
      'Uppal': {
        'landmarks': ['Uppal Railway Station', 'Ramoji Film City nearby', 'LB Stadium', 'Nacharam', 'Habsiguda', 'Ghatkesar'],
        'description': 'Developing residential and commercial area'
      },
      'LB Nagar': {
        'landmarks': ['LB Nagar Metro Station', 'Vanasthalipuram', 'Kamineni Hospital', 'Nagole', 'Champapet', 'Dilsukhnagar nearby'],
        'description': 'Residential suburb'
      },
      'Dilsukhnagar': {
        'landmarks': ['Dilsukhnagar Metro Station', 'Sagar Ring Road', 'Koti', 'Moosarambagh', 'Malakpet', 'Chaitanyapuri'],
        'description': 'Commercial and residential hub'
      },
      'Charminar': {
        'landmarks': ['Charminar Monument', 'Laad Bazaar', 'Mecca Masjid', 'Salar Jung Museum', 'Chowmahalla Palace', 'Pathergatti'],
        'description': 'Historic center and tourist attraction'
      },
      'Abids': {
        'landmarks': ['Abids Circle', 'State Central Library', 'Badshahi Ashurkhana', 'Himayat Nagar', 'Narayanguda', 'Sultan Bazaar'],
        'description': 'Commercial center'
      },
      'Somajiguda': {
        'landmarks': ['Raj Bhavan', 'Yashoda Hospital', 'Somajiguda Circle', 'Khairatabad', 'Banjara Hills nearby', 'Lakdikapul'],
        'description': 'Administrative and medical hub'
      },
      'Panjagutta': {
        'landmarks': ['Panjagutta Metro Station', 'Erragadda', 'NIMS Hospital', 'Mythrivanam', 'Ameerpet nearby', 'SR Nagar'],
        'description': 'Commercial and medical area'
      },
      'Himayatnagar': {
        'landmarks': ['Himayatnagar Metro Station', 'Narayanguda', 'Kavadiguda', 'Liberty', 'Abids nearby', 'Secretariat'],
        'description': 'Central residential area'
      },
      'Nallagandla': {
        'landmarks': ['Nallagandla Metro Station', 'Aparna Cyberzon', 'Kollur', 'Gachibowli nearby', 'Serilingampally', 'Financial District'],
        'description': 'IT corridor and residential area'
      },
    },
    'Pune': {
      'Hinjewadi': {
        'landmarks': ['Rajiv Gandhi Infotech Park', 'Xion Mall', 'Wakad Bridge', 'Phase 1 IT Park', 'Phase 2 IT Park', 'Phase 3 IT Park'],
        'description': 'Major IT hub and tech park'
      },
      'Wakad': {
        'landmarks': ['Wakad Bridge', 'City Pride Theater', 'NIA Park', 'Dange Chowk', 'Hinjewadi Road', 'Shankar Kalat Nagar'],
        'description': 'Rapidly growing residential and commercial area'
      },
      'Baner': {
        'landmarks': ['Baner Pashan Link Road', 'Balewadi Sports Complex', 'Symbiosis University', 'Aundh Road', 'Sus Road', 'Pashan Lake'],
        'description': 'IT corridor and educational hub'
      },
      'Aundh': {
        'landmarks': ['Aundh ITI College', 'University of Pune nearby', 'Aundh-Ravet BRTS', 'Aundh Gaon', 'Pune University', 'IT Park Road'],
        'description': 'Educational and residential area'
      },
      'Viman Nagar': {
        'landmarks': ['Pune Airport', 'Phoenix MarketCity', 'EON IT Park', 'Airport Road', 'Dhanori Road', 'Clover Park'],
        'description': 'Airport area and IT hub'
      },
      'Kharadi': {
        'landmarks': ['EON IT Park', 'Kharadi Knowledge Park', 'Eon Free Zone', 'Chandan Nagar', 'Mundhwa', 'Kharadi Bypass'],
        'description': 'IT and knowledge hub'
      },
      'Magarpatta': {
        'landmarks': ['Magarpatta City', 'Cybercity', 'Seasons Mall', 'Aditi Garden', 'Magarpatta Road', 'Hadapsar nearby'],
        'description': 'Planned IT city and residential township'
      },
      'Koregaon Park': {
        'landmarks': ['Osho Ashram', 'German Bakery', 'Koregaon Park Plaza', 'North Main Road', 'Lane 7', 'Boat Club Road'],
        'description': 'Upscale area with international culture'
      },
      'Camp': {
        'landmarks': ['MG Road', 'East Street', 'Pune Railway Station', 'Camp Market', 'Race Course Road', 'Sassoon Hospital'],
        'description': 'Historic cantonment area'
      },
      'Shivajinagar': {
        'landmarks': ['Shivajinagar Railway Station', 'JM Road', 'Fergusson College', 'Good Luck Chowk', 'Deccan Gymkhana', 'PMT Depot'],
        'description': 'Educational and commercial hub'
      },
      'Deccan': {
        'landmarks': ['Deccan Gymkhana', 'Goodluck Cafe', 'Fergusson College Road', 'Karve Road', 'Tilak Road', 'Garware College'],
        'description': 'Educational and cultural center'
      },
      'Kothrud': {
        'landmarks': ['Kothrud Depot', 'Karve Road', 'SNDT University', 'Kothrud Gaon', 'Mayur Colony', 'Ideal Colony'],
        'description': 'Residential and educational area'
      },
      'Warje': {
        'landmarks': ['Warje Bridge', 'Khadki Railway Station nearby', 'Karve Nagar', 'Warje Malwadi', 'Sus Road', 'Modern College'],
        'description': 'Developing residential area'
      },
      'Katraj': {
        'landmarks': ['Katraj Tunnel', 'Bharati Vidyapeeth', 'Katraj Snake Park', 'Sahakar Nagar', 'COEP Technological University', 'Katraj Ghat'],
        'description': 'Educational and recreational area'
      },
      'Hadapsar': {
        'landmarks': ['Hadapsar Industrial Estate', 'Amanora Mall', 'Magarpatta nearby', 'Hadapsar Railway Station', 'Solapur Road', 'MIDC'],
        'description': 'Industrial and residential hub'
      },
      'Wagholi': {
        'landmarks': ['Wagholi IT Park', 'Kharadi IT Park nearby', 'Wagholi Road', 'Lohegaon Road', 'Nagar Road', 'EON IT Park Extension'],
        'description': 'Emerging IT and residential area'
      },
      'Pimpri': {
        'landmarks': ['Pimpri Railway Station', 'Pimpri Chinchwad Municipal Corporation', 'Sector 27', 'Indrayani Nagar', 'Old Mumbai Road', 'Bhosari nearby'],
        'description': 'Industrial twin city'
      },
      'Chinchwad': {
        'landmarks': ['Chinchwad Railway Station', 'Auto Cluster', 'Sector 23', 'Morya Gosavi Chowk', 'Chinchwad Gaon', 'MIDC Bhosari'],
        'description': 'Industrial and automotive hub'
      },
      'Akurdi': {
        'landmarks': ['Akurdi Railway Station', 'PCMC Office', 'Sector 44', 'Pradhikaran', 'Chinchwad nearby', 'Kasarwadi'],
        'description': 'Industrial area'
      },
      'Nigdi': {
        'landmarks': ['Nigdi Railway Station', 'Pradhikaran', 'Sector 23', 'Akurdi nearby', 'Sangvi', 'Chinchwad East'],
        'description': 'Planned industrial township'
      },
    },
    'Ahmedabad': {
      'Satellite': {
        'landmarks': ['ISRO Space Applications Centre', 'Vastrapur Lake', 'PRL', 'Jodhpur Cross Roads', 'Prahlad Nagar nearby', 'Bopal Road'],
        'description': 'Upscale residential and research area'
      },
      'Vastrapur': {
        'landmarks': ['Vastrapur Lake', 'Gujarat University', 'CEPT University', 'Vastrapur Bus Depot', 'Jodhpur Cross Roads', 'Drive-In Road'],
        'description': 'Educational and recreational hub'
      },
      'Bodakdev': {
        'landmarks': ['Swaminarayan Temple', 'Himalaya Mall', 'Thaltej', 'Bodakdev Cross Roads', 'SG Highway', 'Shilaj Road'],
        'description': 'Upscale residential area'
      },
      'Prahlad Nagar': {
        'landmarks': ['Prahlad Nagar Garden', 'Corporate Road', 'Satellite Road', 'Jodhpur Cross Roads', 'Vastrapur nearby', 'SG Highway'],
        'description': 'Corporate and residential area'
      },
      'Navrangpura': {
        'landmarks': ['Gujarat University', 'Law Garden', 'Commerce Six Road', 'Navrangpura Police Station', 'Income Tax Circle', 'Mithakhali'],
        'description': 'Educational and commercial center'
      },
      'C.G. Road': {
        'landmarks': ['Navrangpura', 'Mithakhali Six Roads', 'Pantaloons', 'CG Road Shopping', 'Ellisbridge nearby', 'Paldi Cross Roads'],
        'description': 'Major commercial corridor'
      },
      'Law Garden': {
        'landmarks': ['Law Garden Night Market', 'Fernandes Bridge', 'Gujarat High Court', 'Law Garden Restaurant', 'Mithakhali Circle', 'Income Tax Circle'],
        'description': 'Cultural and legal hub'
      },
      'Ellis Bridge': {
        'landmarks': ['Ellis Bridge', 'Gujarat College', 'Income Tax Circle', 'Sardar Bridge', 'Sabarmati River', 'Relief Road'],
        'description': 'Historic area and river crossing'
      },
      'Paldi': {
        'landmarks': ['Gujarat Vidyapith', 'Sardar Patel Stadium nearby', 'Paldi Char Rasta', 'Ellisbridge nearby', 'Usmanpura', 'Navjivan'],
        'description': 'Educational and residential area'
      },
      'Ashram Road': {
        'landmarks': ['Sabarmati Ashram', 'Ahmedabad Railway Station', 'Gandhi Bridge', 'Paldi nearby', 'Ellisbridge', 'Usmanpura'],
        'description': 'Historic and transport corridor'
      },
      'Maninagar': {
        'landmarks': ['Maninagar Railway Station', 'APMC Market', 'Kankaria Lake nearby', 'Maninagar East', 'Shahpur', 'Khokhara'],
        'description': 'Commercial and transport hub'
      },
      'Ghatlodia': {
        'landmarks': ['Ghatlodia Circle', 'S.G. Highway', 'Science City nearby', 'Sola Bridge', 'Naranpura', 'Chandkheda nearby'],
        'description': 'Developing residential area'
      },
      'Bopal': {
        'landmarks': ['Bopal Cross Roads', 'Shilaj', 'GIFT City nearby', 'Ambli', 'Ghuma Circle', 'SG Highway'],
        'description': 'Emerging IT and residential hub'
      },
      'Shela': {
        'landmarks': ['Shela Crossroads', 'Bopal nearby', 'S.G. Highway', 'Ambli Bopal Road', 'Ghuma', 'GIFT City Road'],
        'description': 'Developing suburban area'
      },
      'Chandkheda': {
        'landmarks': ['Chandkheda Circle', 'Motera Stadium nearby', 'Ghatlodia nearby', 'Sabarmati', 'Visat', 'Koba Road'],
        'description': 'Residential and developing area'
      },
      'Motera': {
        'landmarks': ['Narendra Modi Stadium', 'Sabarmati River', 'Chandkheda nearby', 'Motera Bus Depot', 'Sabarmati Riverfront', 'SG Highway'],
        'description': 'Sports and entertainment hub'
      },
      'Naroda': {
        'landmarks': ['Naroda GIDC', 'Naroda Railway Station', 'Industrial Area', 'Naroda Patiya', 'CTM Cross Roads', 'Dehgam Road'],
        'description': 'Major industrial area'
      },
      'Odhav': {
        'landmarks': ['Odhav Railway Station', 'GIDC Odhav', 'Industrial Estate', 'Rakhial', 'Kathwada Road', 'Nikol'],
        'description': 'Industrial hub'
      },
      'Vatva': {
        'landmarks': ['Vatva GIDC', 'Vatva Railway Station', 'Chemical Industries', 'Narol Circle', 'Kathwada GIDC', 'Sarkhej Road'],
        'description': 'Chemical and industrial area'
      },
      'Narol': {
        'landmarks': ['Narol-Sarkhej Highway', 'Ahmedabad-Vadodara Highway', 'Vatva nearby', 'Kathwada Road', 'Sarkhej', 'Highway Junction'],
        'description': 'Highway junction and logistics hub'
      },
    },
    'Jaipur': {
      'C-Scheme': {
        'landmarks': ['Raj Mandir Cinema', 'Panch Batti', 'MI Road', 'Rambagh Circle', 'SMS Stadium nearby', 'Central Park'],
        'description': 'Central business and commercial district'
      },
      'Malviya Nagar': {
        'landmarks': ['Malviya Nagar Railway Station', 'Jhalana Leopard Safari nearby', 'Malviya Nagar Main Market', 'Durgapura', 'Shyam Nagar nearby', 'JLN Marg'],
        'description': 'Planned residential area'
      },
      'Vaishali Nagar': {
        'landmarks': ['Vaishali Nagar Metro Station', 'World Trade Park', 'Celebration Mall', 'Ajmer Road', 'Vaishali Circle', 'JDA Market'],
        'description': 'Modern commercial and residential hub'
      },
      'Mansarovar': {
        'landmarks': ['Mansarovar Metro Station', 'Gaurav Tower', 'JLN Marg', 'Mansarovar Park', 'Shipra Path', 'Barkat Nagar'],
        'description': 'Planned residential sector'
      },
      'Jagatpura': {
        'landmarks': ['Jagatpura Railway Station', 'Mahindra SEZ', 'Jagatpura Road', 'Malviya Nagar nearby', 'Heera Path', 'Jagatpura Market'],
        'description': 'Industrial and residential area'
      },
      'Tonk Road': {
        'landmarks': ['Sitapura Industrial Area', 'World Trade Park', 'Transport Nagar', 'Tonk Road Railway Station', 'Mahaveer Nagar', 'Sitapura RIICO'],
        'description': 'Industrial and commercial corridor'
      },
      'Ajmer Road': {
        'landmarks': ['Jaipur International Airport', 'Kukas', 'Behror Highway', 'Sodala nearby', 'Jhotwara', 'NH-8'],
        'description': 'Airport corridor and highway'
      },
      'Sikar Road': {
        'landmarks': ['Sikar Road Railway Station', 'Chomu', 'Industrial Area', 'Amber Road', 'Kalwar Road', 'RIICO Industrial Area'],
        'description': 'Industrial and transport corridor'
      },
      'Sanganer': {
        'landmarks': ['Jaipur Airport', 'Sanganer Railway Station', 'Block Printing Industry', 'Sanganer Sadar', 'Airport Road', 'Bagru Road'],
        'description': 'Airport area and traditional crafts'
      },
      'Sodala': {
        'landmarks': ['Sodala Railway Station', 'Civil Lines nearby', 'Ajmer Road', 'Tonk Road nearby', 'Hathroi', 'Durgapura'],
        'description': 'Residential and transport area'
      },
      'Bani Park': {
        'landmarks': ['Bani Park Railway Station', 'Sawai Mansingh Stadium nearby', 'Bani Park Main Road', 'Civil Lines', 'Gopalpura', 'Raja Park nearby'],
        'description': 'Residential area near stadium'
      },
      'Civil Lines': {
        'landmarks': ['Jaipur Railway Station', 'Government Offices', 'Secretariat', 'High Court', 'Collectorate', 'GPO'],
        'description': 'Administrative and transport hub'
      },
      'Raja Park': {
        'landmarks': ['Raja Park Railway Station', 'Lalkothi nearby', 'Raja Park Main Road', 'Bani Park nearby', 'Hathroi Fort', 'Adarsh Nagar'],
        'description': 'Residential area'
      },
      'Lal Kothi': {
        'landmarks': ['SMS Medical College', 'Sawai Mansingh Hospital', 'Government Hospital', 'SMS Stadium', 'Rambagh Palace nearby', 'Bhawani Singh Road'],
        'description': 'Medical and healthcare hub'
      },
      'Bapu Nagar': {
        'landmarks': ['Bapu Nagar Railway Station', 'Industrial Area nearby', 'Bapu Nagar Market', 'Kalwar Road', 'Jhotwara nearby', 'Sikar Road'],
        'description': 'Residential and industrial area'
      },
      'Shyam Nagar': {
        'landmarks': ['Shyam Nagar Railway Station', 'Ajmer Road nearby', 'Shyam Nagar Extension', 'Heera Path', 'Sodala nearby', 'Kalwar Road'],
        'description': 'Residential locality'
      },
      'Vidhyadhar Nagar': {
        'landmarks': ['Vidhyadhar Nagar Metro Station', 'Jal Mahal nearby', 'Sikar Road', 'Vidhyadhar Nagar Market', 'Kalwar Road', 'Amber Road'],
        'description': 'Planned residential sector'
      },
      'Pratap Nagar': {
        'landmarks': ['Pratap Nagar Railway Station', 'Chitrakoot nearby', 'Pratap Nagar Extension', 'Sanganer Road', 'JLN Marg', 'Murlipura'],
        'description': 'Residential area'
      },
      'Chitrakoot': {
        'landmarks': ['Chitrakoot Railway Station', 'Vaishali Nagar nearby', 'Chitrakoot Stadium', 'Gopalpura Bypass', 'World Trade Park nearby', 'JLN Marg'],
        'description': 'Residential and commercial area'
      },
      'Muhana': {
        'landmarks': ['Muhana Mandi', 'Jaipur-Delhi Highway', 'Agricultural Market', 'Muhana Industrial Area', 'Delhi Road', 'Shajahanpur'],
        'description': 'Agricultural market and highway junction'
      },
    },
    'Surat': {
      'Adajan': {
        'landmarks': ['VR Surat Mall', 'Adajan Patiya', 'Sardar Bridge nearby', 'Adajan Gam', 'Pal Road', 'Dumas Road'],
        'description': 'Modern commercial and residential hub'
      },
      'Vesu': {
        'landmarks': ['Vesu Main Road', 'VR Surat nearby', 'Piplod Circle', 'Vesu Cross Road', 'Dumas Road', 'Adajan nearby'],
        'description': 'Upscale residential area'
      },
      'Pal': {
        'landmarks': ['Pal RTO', 'Pal Hazira Road', 'ONGC nearby', 'Pal Gam', 'Magdalla Port nearby', 'Hazira Road'],
        'description': 'Administrative and industrial area'
      },
      'Citylight': {
        'landmarks': ['City Light Railway Station', 'BRTS Citylight', 'Commercial Area', 'Citylight Main Road', 'Ring Road nearby', 'Parle Point'],
        'description': 'Commercial and residential hub'
      },
      'Ghod Dod Road': {
        'landmarks': ['Ghod Dod Road Shopping', 'Railway Station nearby', 'Commercial Complex', 'Rushabh Tower', 'VT Road', 'Nanpura nearby'],
        'description': 'Major commercial corridor'
      },
      'Ring Road': {
        'landmarks': ['Ring Road Shopping', 'Udhna Railway Station nearby', 'Ring Road Circle', 'Puna Gam', 'Sagrampura', 'Citylight nearby'],
        'description': 'Commercial and transport corridor'
      },
      'Piplod': {
        'landmarks': ['Piplod BRTS', 'Veer Narmad South Gujarat University', 'Reliance Township', 'Piplod Main Road', 'Athwa Gate nearby', 'Vesu Road'],
        'description': 'Educational and residential area'
      },
      'Udhna': {
        'landmarks': ['Udhna Railway Station', 'Udhna GIDC', 'Industrial Area', 'Udhna Magdalla Road', 'Pandesara GIDC', 'NH-8'],
        'description': 'Major railway junction and industrial hub'
      },
      'Katargam': {
        'landmarks': ['Katargam GIDC', 'Katargam Railway Station', 'Industrial Estate', 'Katargam Cross Road', 'Singanpore Road', 'Kamrej Road'],
        'description': 'Industrial and textile hub'
      },
      'Varachha': {
        'landmarks': ['Varachha Road', 'Textile Market', 'Diamond Market nearby', 'Varachha Main Road', 'Sargam Shopping Center', 'Kapodra'],
        'description': 'Commercial and textile center'
      },
      'Rander': {
        'landmarks': ['Rander Road', 'Tapi River', 'ONGC Township', 'Rander Bridge', 'Hazira Road', 'Port Area'],
        'description': 'Industrial and residential area'
      },
      'Nanpura': {
        'landmarks': ['Nanpura Railway Station', 'Old Surat area', 'Chowk Bazaar', 'Castle Mill', 'VT Road', 'Ghod Dod Road nearby'],
        'description': 'Historic commercial area'
      },
      'Athwa': {
        'landmarks': ['Athwa Gate', 'Athwa BRTS', 'Commercial Area', 'Athwa Lines', 'LP Savani Road', 'Piplod nearby'],
        'description': 'Commercial and transport hub'
      },
      'Majura Gate': {
        'landmarks': ['Majura Gate Railway Station', 'Old City area', 'Majura Gate Market', 'Nanpura nearby', 'Castle Mill nearby', 'VT Road'],
        'description': 'Historic area and transport hub'
      },
      'Textile Market': {
        'landmarks': ['Surat Textile Market', 'Ring Road', 'Wholesale Hub', 'Cloth Market', 'Varachha Road nearby', 'Sahara Darwaja'],
        'description': 'Major textile trading center'
      },
      'Diamond Market': {
        'landmarks': ['Surat Diamond Bourse', 'Varachha Road', 'Diamond Industry', 'Mahidharpura', 'Diamond Exchange', 'Katargam GIDC nearby'],
        'description': 'Global diamond trading hub'
      },
      'Ved Road': {
        'landmarks': ['Ved Road Railway Station', 'Ved Road BRTS', 'Ved Road Market', 'Chowk Bazaar nearby', 'Salabatpura', 'Gopipura'],
        'description': 'Transport and residential area'
      },
      'Althan': {
        'landmarks': ['Althan Garden', 'Sarthana Nature Park nearby', 'Althan Main Road', 'Jahangirpura', 'Sarthana Forest', 'Dumas Road nearby'],
        'description': 'Residential area with green spaces'
      },
      'Dumas Road': {
        'landmarks': ['Dumas Beach', 'Suvali Beach', 'Coastal Highway', 'Hazira Port nearby', 'ONGC', 'Magdalla'],
        'description': 'Coastal area and beach destination'
      },
      'Magdalla': {
        'landmarks': ['Magdalla Port', 'Hazira ONGC', 'Industrial Port', 'Hazira Road', 'Port Trust', 'Chemical Industries'],
        'description': 'Port and industrial area'
      },
    },
  };

  // Legacy format for backward compatibility - simple list structure
  static const Map<String, List<String>> _metroSectors = {
    'Mumbai': [
      'Andheri',
      'Bandra',
      'Borivali',
      'Colaba',
      'Dadar',
      'Fort',
      'Goregaon',
      'Juhu',
      'Kandivali',
      'Lower Parel',
      'Malad',
      'Marine Drive',
      'Mulund',
      'Nariman Point',
      'Powai',
      'Santa Cruz',
      'Thane',
      'Versova',
      'Vikhroli',
      'Worli',
    ],
    'Delhi': [
      'Connaught Place',
      'Karol Bagh',
      'Lajpat Nagar',
      'Noida',
      'Gurgaon',
      'Faridabad',
      'Ghaziabad',
      'Greater Noida',
      'Rohini',
      'Dwarka',
      'Vasant Kunj',
      'Saket',
      'Nehru Place',
      'Pitampura',
      'Janakpuri',
      'Laxmi Nagar',
      'Mayur Vihar',
      'Preet Vihar',
      'Shahdara',
      'Tilak Nagar',
    ],
    'Bengaluru': [
      'Whitefield',
      'Electronic City',
      'Koramangala',
      'Indiranagar',
      'HSR Layout',
      'BTM Layout',
      'Jayanagar',
      'Marathahalli',
      'Sarjapur Road',
      'Bannerghatta Road',
      'Hebbal',
      'Yelahanka',
      'JP Nagar',
      'Rajajinagar',
      'Malleshwaram',
      'Basavanagudi',
      'Commercial Street',
      'MG Road',
      'Brigade Road',
      'Richmond Town',
    ],
    'Kolkata': [
      'Park Street',
      'Salt Lake City',
      'New Town',
      'Howrah',
      'Ballygunge',
      'Alipore',
      'Tollygunge',
      'Jadavpur',
      'Rajarhat',
      'Dum Dum',
      'Barasat',
      'Garia',
      'Behala',
      'Kasba',
      'Gariahat',
      'Esplanade',
      'Sealdah',
      'Shyambazar',
      'Ultadanga',
      'Belghoria',
    ],
    'Chennai': [
      'T. Nagar',
      'Anna Nagar',
      'Adyar',
      'Velachery',
      'OMR (Old Mahabalipuram Road)',
      'Porur',
      'Tambaram',
      'Chrompet',
      'Guindy',
      'Nungambakkam',
      'Mylapore',
      'Alwarpet',
      'Egmore',
      'Kilpauk',
      'Royapettah',
      'Triplicane',
      'Kodambakkam',
      'Vadapalani',
      'Ashok Nagar',
      'Besant Nagar',
    ],
    'Hyderabad': [
      'HITEC City',
      'Gachibowli',
      'Madhapur',
      'Jubilee Hills',
      'Banjara Hills',
      'Kondapur',
      'Miyapur',
      'Secunderabad',
      'Begumpet',
      'Ameerpet',
      'Kukatpally',
      'Uppal',
      'LB Nagar',
      'Dilsukhnagar',
      'Charminar',
      'Abids',
      'Somajiguda',
      'Panjagutta',
      'Himayatnagar',
      'Nallagandla',
    ],
    'Pune': [
      'Hinjewadi',
      'Wakad',
      'Baner',
      'Aundh',
      'Viman Nagar',
      'Kharadi',
      'Magarpatta',
      'Koregaon Park',
      'Camp',
      'Shivajinagar',
      'Deccan',
      'Kothrud',
      'Warje',
      'Katraj',
      'Hadapsar',
      'Wagholi',
      'Pimpri',
      'Chinchwad',
      'Akurdi',
      'Nigdi',
    ],
    'Ahmedabad': [
      'Satellite',
      'Vastrapur',
      'Bodakdev',
      'Prahlad Nagar',
      'Navrangpura',
      'C.G. Road',
      'Law Garden',
      'Ellis Bridge',
      'Paldi',
      'Ashram Road',
      'Maninagar',
      'Ghatlodia',
      'Bopal',
      'Shela',
      'Chandkheda',
      'Motera',
      'Naroda',
      'Odhav',
      'Vatva',
      'Narol',
    ],
    'Jaipur': [
      'C-Scheme',
      'Malviya Nagar',
      'Vaishali Nagar',
      'Mansarovar',
      'Jagatpura',
      'Tonk Road',
      'Ajmer Road',
      'Sikar Road',
      'Sanganer',
      'Sodala',
      'Bani Park',
      'Civil Lines',
      'Raja Park',
      'Lal Kothi',
      'Bapu Nagar',
      'Shyam Nagar',
      'Vidhyadhar Nagar',
      'Pratap Nagar',
      'Chitrakoot',
      'Muhana',
    ],
    'Surat': [
      'Adajan',
      'Vesu',
      'Pal',
      'Citylight',
      'Ghod Dod Road',
      'Ring Road',
      'Piplod',
      'Udhna',
      'Katargam',
      'Varachha',
      'Rander',
      'Nanpura',
      'Athwa',
      'Majura Gate',
      'Textile Market',
      'Diamond Market',
      'Ved Road',
      'Althan',
      'Dumas Road',
      'Magdalla',
    ],
  };

  /// Get all available metro cities
  static List<String> getMetroCities() {
    return _metroSectors.keys.toList();
  }

  /// Get sectors for a specific metro city
  static List<String> getSectorsForCity(String city) {
    return _metroSectors[city] ?? [];
  }

  /// Get landmarks for a specific sector in a city
  static List<String> getLandmarksForSector(String city, String sector) {
    final cityData = _metroSectorsWithLandmarks[city];
    if (cityData != null) {
      final sectorData = cityData[sector];
      if (sectorData != null && sectorData['landmarks'] != null) {
        return List<String>.from(sectorData['landmarks']);
      }
    }
    return [];
  }

  /// Get description for a specific sector in a city
  static String getDescriptionForSector(String city, String sector) {
    final cityData = _metroSectorsWithLandmarks[city];
    if (cityData != null) {
      final sectorData = cityData[sector];
      if (sectorData != null && sectorData['description'] != null) {
        return sectorData['description'];
      }
    }
    return 'No description available';
  }

  /// Check if a city has sectors defined
  static bool hasSectors(String city) {
    return _metroSectors.containsKey(city) && _metroSectors[city]!.isNotEmpty;
  }

  /// Get formatted address combining city and sector
  static String getFormattedAddress(String city, String? sector) {
    if (sector == null || sector.isEmpty) {
      return '$city, India';
    }
    return '$sector, $city, India';
  }

  /// Parse a formatted address to extract city and sector
  static Map<String, String?> parseFormattedAddress(String address) {
    final parts = address.split(', ');
    if (parts.length >= 2 && parts.last == 'India') {
      if (parts.length == 2) {
        // Format: "City, India"
        return {'city': parts[0], 'sector': null};
      } else if (parts.length == 3) {
        // Format: "Sector, City, India"
        return {'city': parts[1], 'sector': parts[0]};
      }
    }
    return {'city': address, 'sector': null};
  }

  /// Search for sectors within a city based on query
  static List<String> searchSectorsInCity(String city, String query) {
    final sectors = getSectorsForCity(city);
    if (query.isEmpty) return sectors;
    
    return sectors
        .where((sector) => sector.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  /// Get all sectors from all cities (for global search)
  static List<String> getAllSectors() {
    final allSectors = <String>[];
    for (final sectors in _metroSectors.values) {
      allSectors.addAll(sectors);
    }
    return allSectors;
  }

  /// Find which city a sector belongs to
  static String? getCityForSector(String sector) {
    for (final entry in _metroSectors.entries) {
      if (entry.value.contains(sector)) {
        return entry.key;
      }
    }
    return null;
  }

  /// Get enhanced sector info with landmarks and description
  static Map<String, dynamic>? getEnhancedSectorInfo(String city, String sector) {
    final cityData = _metroSectorsWithLandmarks[city];
    if (cityData != null && cityData[sector] != null) {
      return cityData[sector];
    }
    return null;
  }

  /// Get all landmarks for a specific sector in a city
  static List<String> getAllLandmarksForSector(String city, String sector) {
    return getLandmarksForSector(city, sector);
  }

  /// Search landmarks within a sector based on query
  static List<String> searchLandmarksInSector(String city, String sector, String query) {
    final landmarks = getLandmarksForSector(city, sector);
    if (query.isEmpty) return landmarks;
    
    return landmarks
        .where((landmark) => landmark.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  /// Get all landmarks for a city (across all sectors)
  static List<String> getAllLandmarksForCity(String city) {
    final allLandmarks = <String>[];
    final cityData = _metroSectorsWithLandmarks[city];
    if (cityData != null) {
      for (final sectorData in cityData.values) {
        if (sectorData['landmarks'] != null) {
          allLandmarks.addAll(List<String>.from(sectorData['landmarks']));
        }
      }
    }
    return allLandmarks.toSet().toList(); // Remove duplicates
  }
}