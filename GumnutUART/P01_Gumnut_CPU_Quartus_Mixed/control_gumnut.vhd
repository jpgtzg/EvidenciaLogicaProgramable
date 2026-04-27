LIBRARY ieee;
USE ieee.std_logic_1164.all, ieee.numeric_std.all;

ENTITY control_gumnut IS
    PORT(
        CLOCK_50 : IN  std_logic;
        KEY      : IN  std_logic_vector(1 DOWNTO 0);
        SW       : IN  std_logic_vector(9 DOWNTO 0);
        LEDR     : OUT std_logic_vector(9 DOWNTO 0);
        GPIO     : INOUT STD_LOGIC_VECTOR(35 DOWNTO 0)
    );
END control_gumnut;

ARCHITECTURE Structural OF control_gumnut IS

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
	 
    COMPONENT hex_display_4digit IS
        PORT(
            clk      : IN  STD_LOGIC;
            rst      : IN  STD_LOGIC;
            number   : IN  UNSIGNED(15 DOWNTO 0);
            segA     : OUT STD_LOGIC;
            segB     : OUT STD_LOGIC;
            segC     : OUT STD_LOGIC;
            segD     : OUT STD_LOGIC;
            segE     : OUT STD_LOGIC;
            segF     : OUT STD_LOGIC;
            segG     : OUT STD_LOGIC;
            segDP    : OUT STD_LOGIC;
            dig1     : OUT STD_LOGIC;
            dig2     : OUT STD_LOGIC;
            dig3     : OUT STD_LOGIC;
            dig4     : OUT STD_LOGIC
        );
    END COMPONENT;
	 
	 -- this is the part that decodes a hex number into a decimal digit 
    COMPONENT bin_to_bcd IS
        PORT(
            bin : IN  UNSIGNED(7 DOWNTO 0);
            bcd : OUT UNSIGNED(15 DOWNTO 0)
        );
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
    SIGNAL rx_busy_prev : STD_LOGIC := '0'; -- for falling edge detection
    SIGNAL rx_error_s : STD_LOGIC;
    SIGNAL rx_data_s  : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL tx_busy_s  : STD_LOGIC;
    SIGNAL rx_ready_s : STD_LOGIC := '0'; -- true data-ready latch

    SIGNAL ledr_s  : std_logic_vector(9 DOWNTO 0) := (OTHERS => '0');
    SIGNAL score_s : UNSIGNED(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL digit_s : UNSIGNED(15 DOWNTO 0);
	 	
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
        port_we_o,
        port_ack_i,  
        port_adr_o(7 DOWNTO 0),
        port_dat_o(7 DOWNTO 0),
        port_dat_i(7 DOWNTO 0),
        int_req,
        int_ack
    );
	 
    display : hex_display_4digit PORT MAP(
        clk   => CLOCK_50,
        rst   => rst_i,
        number => digit_s,
        segA  => GPIO(1),
        segB  => GPIO(3),
        segC  => GPIO(5),
        segD  => GPIO(7),
        segE  => GPIO(9),
        segF  => GPIO(11),
        segG  => GPIO(13),
        segDP => GPIO(15),
        dig1  => GPIO(27),
        dig2  => GPIO(29),
        dig3  => GPIO(31),
        dig4  => GPIO(33)
    );
	 
    bcd_conv : bin_to_bcd PORT MAP(
        bin => score_s,
        bcd => digit_s
    );

    --   0x00 = builtin leds
    --   0x01 = display
    --   0x02 = pushbtn
    --   0x03 = GPIO connected buttons
    --   0x04 = Hex display
    --   0x05 = tx_flag
    --   0x06 = tx_data
    --   0x07 = rx_flag (data-ready latch, cleared on rx_data read)
    --   0x08 = rx_data
    --   0x09 = PCB Leds
    --   0x0A = score (written by gumnut, passed through bin_to_bcd to display)

    -- rx_ready latch: set on falling edge of rx_busy (byte complete),
    -- cleared when Gumnut reads rx_data (address 8)
	 -- i added this process because for some reason, tx signals were being mixed up with rx if the rx_busy was not 
	 -- in the correct timing 
    PROCESS(clk_i)
    BEGIN
        IF rising_edge(clk_i) THEN
            rx_busy_prev <= rx_busy_s;
            IF rst_i = '1' THEN
                rx_ready_s <= '0';
            ELSE
                -- set when byte just finished arriving
                IF rx_busy_s = '0' AND rx_busy_prev = '1' THEN
                    rx_ready_s <= '1';
                END IF;
                -- clear when Gumnut reads rx_data
                IF port_cyc_o = '1' AND port_stb_o = '1' AND port_we_o = '0' AND
                   to_integer(port_adr_o) = 8 THEN
                    rx_ready_s <= '0';
                END IF;
            END IF;
        END IF;
    END PROCESS;

    -- only writes
    PROCESS(clk_i)
    BEGIN
        IF rising_edge(clk_i) THEN
            tx_ena_s <= '1';
            IF rst_i = '1' THEN
                ledr_s(7 DOWNTO 0) <= (OTHERS => '0');
            ELSE
                IF port_cyc_o = '1' AND port_stb_o = '1' AND port_we_o = '1' THEN
                    CASE to_integer(port_adr_o) IS
                        WHEN 0 =>
                            ledr_s(7 DOWNTO 0) <= port_dat_o;
                        WHEN 6 =>
                            tx_data_s <= port_dat_o;
                            tx_ena_s  <= '0';
                        WHEN 9 =>
                            -- forward, reverse, neutral
                            GPIO(16) <= port_dat_o(0);
                            GPIO(20) <= port_dat_o(1);
                            GPIO(18) <= port_dat_o(2);
                        WHEN 10 => score_s <= UNSIGNED(port_dat_o);
                        WHEN OTHERS => NULL;
                    END CASE;
                END IF;
            END IF;
        END IF;
    END PROCESS;

    -- only reads
    PROCESS(clk_i)
    BEGIN
        port_dat_i <= (OTHERS => '0');
        IF port_cyc_o = '1' AND port_stb_o = '1' AND port_we_o = '0' THEN
            CASE to_integer(port_adr_o) IS
                WHEN 2 => port_dat_i <= "0000000" & NOT KEY(1); 
                WHEN 3 => port_dat_i <= "0" & GPIO(12) & GPIO(14) & GPIO(10) & NOT GPIO(8) & NOT GPIO(6) & NOT GPIO(4) & NOT GPIO(2);
                WHEN 5 => port_dat_i <= "0000000" & NOT tx_busy_s;
                WHEN 7 => port_dat_i <= "0000000" & rx_ready_s; -- true data-ready latch
                WHEN 8 => port_dat_i <= rx_data_s;
                WHEN OTHERS => port_dat_i <= (OTHERS => '0');
            END CASE;
        END IF;
    END PROCESS;
	
    ledr_s(8) <= rx_busy_s;
    ledr_s(9) <= tx_busy_s;
    LEDR      <= ledr_s;

END Structural;