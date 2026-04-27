LIBRARY ieee;
USE ieee.std_logic_1164.all, ieee.numeric_std.all;

ENTITY de10lite IS
    PORT(
        CLOCK_50 : IN  std_logic;
        KEY      : IN  std_logic_vector(1 DOWNTO 0);
        SW       : IN  std_logic_vector(9 DOWNTO 0);
        LEDR     : OUT std_logic_vector(9 DOWNTO 0);
        GPIO     : INOUT STD_LOGIC_VECTOR(35 DOWNTO 0)
    );
END de10lite;

ARCHITECTURE Structural OF de10lite IS

    COMPONENT gumnut_with_mem IS
        GENERIC(
            IMem_file_name : string  := "gasm_text.dat";
            DMem_file_name : string  := "gasm_data.dat";
            debug          : boolean := false);
        PORT(
            clk_i       : in  std_logic;
            rst_i       : in  std_logic;
            port_cyc_o  : out std_logic;
            port_stb_o  : out std_logic;
            port_we_o   : out std_logic;
            port_ack_i  : in  std_logic;
            port_adr_o  : out unsigned(7 downto 0);
            port_dat_o  : out std_logic_vector(7 downto 0);
            port_dat_i  : in  std_logic_vector(7 downto 0);
            int_req     : in  std_logic;
            int_ack     : out std_logic);
    END COMPONENT;

    COMPONENT uart IS
        GENERIC(
            clk_freq  : INTEGER   := 50_000_000;
            baud_rate : INTEGER   := 115_200;
            os_rate   : INTEGER   := 16;
            d_width   : INTEGER   := 8;
            parity    : INTEGER   := 0;
            parity_eo : STD_LOGIC := '0');
        PORT(
            clk      : IN  STD_LOGIC;
            reset_n  : IN  STD_LOGIC;
            tx_ena   : IN  STD_LOGIC;
            tx_data  : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            rx       : IN  STD_LOGIC;
            rx_busy  : OUT STD_LOGIC;
            rx_error : OUT STD_LOGIC;
            rx_data  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
            tx_busy  : OUT STD_LOGIC;
            tx       : OUT STD_LOGIC);
    END COMPONENT;

    SIGNAL clk_i      : std_logic;
    SIGNAL rst_i      : std_logic;
    SIGNAL port_cyc_o : std_logic;
    SIGNAL port_stb_o : std_logic;
    SIGNAL port_we_o  : std_logic;
    SIGNAL port_ack_i : std_logic;
    SIGNAL port_adr_o : unsigned(7 downto 0);
    SIGNAL port_dat_o : std_logic_vector(7 downto 0);
    SIGNAL port_dat_i : std_logic_vector(7 downto 0);
    SIGNAL int_req    : std_logic;
    SIGNAL int_ack    : std_logic;

    SIGNAL tx_ena_s   : STD_LOGIC := '1';
    SIGNAL tx_data_s  : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL rx_busy_s  : STD_LOGIC;
    SIGNAL rx_error_s : STD_LOGIC;
    SIGNAL rx_data_s  : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL tx_busy_s  : STD_LOGIC;

    SIGNAL ledr_s : std_logic_vector(9 DOWNTO 0) := (OTHERS => '0');

BEGIN

    clk_i      <= CLOCK_50;
    rst_i      <= not KEY(0);
    port_ack_i <= '1';
    int_req    <= '0';

    uart_0 : uart PORT MAP(
        clk      => CLOCK_50,
        reset_n  => NOT rst_i,
        tx_ena   => tx_ena_s,
        tx_data  => tx_data_s,
        rx       => GPIO(24),
        rx_busy  => rx_busy_s,
        rx_error => rx_error_s,
        rx_data  => rx_data_s,
        tx_busy  => tx_busy_s,
        tx       => GPIO(25)
    );

    gumnut : COMPONENT gumnut_with_mem PORT MAP(
        clk_i,
        rst_i,
        port_cyc_o, 
        port_stb_o, 
        port_we_o,  -- escritura (1) lectura (0)
        port_ack_i,  
        port_adr_o(7 DOWNTO 0), -- bus de direcciones 
        port_dat_o(7 DOWNTO 0), -- bus de datos (cuando se hace out en el ensambador )
        port_dat_i(7 DOWNTO 0), -- bus de datos (cuando se hace in  en el codigo ensamblador)
        int_req,
        int_ack
    );


    --   0x00 = leds
    --   0x01 = display
    --   0x02 = pushbtn
    --   0x03 = switches
    --   0x04 = uart_flag
    --   0x05 = uart_data
	-- aca solo se hacen escrituiras pero tienen que estar timeadas con el reloj
	PROCESS(clk_i)
	BEGIN
		 IF rising_edge(clk_i) THEN
			  tx_ena_s <= '1';
			  IF rst_i = '1' THEN
					ledr_s(7 DOWNTO 0) <= (OTHERS => '0');
					tx_ena_s           <= '1';
			  ELSE
					IF port_cyc_o = '1' AND port_stb_o = '1' AND port_we_o = '1' THEN
						 CASE to_integer(port_adr_o) IS
							  WHEN 0 =>
									ledr_s(7 DOWNTO 0) <= port_dat_o;
							  WHEN 5 =>
									tx_data_s <= port_dat_o;
									tx_ena_s  <= '0';
							  WHEN OTHERS => NULL;
						 END CASE;
					END IF;
					IF tx_busy_s = '1' THEN
						 tx_ena_s <= '1';
					END IF;
			  END IF;
		 END IF;
	END PROCESS;

	-- aqui solo se hacen lecturas  
	PROCESS(port_adr_o, port_cyc_o, port_stb_o, port_we_o, KEY, SW, tx_busy_s, rx_data_s)
	BEGIN
		 port_dat_i <= (OTHERS 	=> '0');
		 IF port_cyc_o = '1' AND port_stb_o = '1' AND port_we_o = '0' THEN
			  CASE to_integer(port_adr_o) IS
					WHEN 2 => port_dat_i <= "0000000" & NOT KEY(1);
					WHEN 3 => port_dat_i <= SW(7 DOWNTO 0);
					WHEN 4 => port_dat_i <= "0000000" & NOT tx_busy_s;
					WHEN 5 => port_dat_i <= rx_data_s;
					WHEN OTHERS => port_dat_i <= (OTHERS => '0');
			  END CASE;
		 END IF;
	END PROCESS;
	 
    ledr_s(8) <= rx_error_s;
    ledr_s(9) <= tx_busy_s;
    LEDR      <= ledr_s;

END Structural;