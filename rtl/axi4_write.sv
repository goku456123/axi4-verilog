{\rtf1\ansi\ansicpg1252\cocoartf2761
\cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
{\colortbl;\red255\green255\blue255;}
{\*\expandedcolortbl;;}
\paperw11900\paperh16840\margl1440\margr1440\vieww11520\viewh8400\viewkind0
\pard\tx720\tx1440\tx2160\tx2880\tx3600\tx4320\tx5040\tx5760\tx6480\tx7200\tx7920\tx8640\pardirnatural\partightenfactor0

\f0\fs24 \cf0 module axi_write_master #(\
  parameter ID_WIDTH = 4,\
  parameter ADDR_WIDTH = 32,\
  parameter DATA_WIDTH = 32\
)(\
  input wire ACLK,\
  input wire ARESETN,\
  \
  //Write address channel\
  output reg [ID_WIDTH - 1:0] AWID,\
  output reg [ADDR_WIDTH - 1:0] AWADDR,\
  output reg [3:0] AWLEN,\
  output reg [2:0] AWSIZE,\
  output reg [1:0] AWBURST,\
  output reg AWVALID,\
  input wire AWREADY,\
  \
  //Write Data Channel\
  output reg [ID_WIDTH - 1:0] WID,\
  output reg [DATA_WIDTH - 1:0] WDATA,\
  output reg [DATA_WIDTH/8)-1:0] WSTRB,\
  output reg WLAST,\
  output reg WVALID,\
  input wire WREADY,\
  \
  //Write Response Channel\
  input wire [ID_WIDTH - 1:0] BID,\
  input wire [1:0] BRESP,\
  input wire BVALID,\
  output reg BREADY\
);\
  \
  //Internal registers\
  reg[3:0] beat_cnt;\
  \
    // FSM states\
    typedef enum logic [1:0] \{IDLE, ADDR_PHASE, DATA_PHASE, RESP_PHASE\} state_t;\
    state_t state;\
  \
  always @(posedge ACLK or negedge ARESETN)\
    begin\
      if(!ARESETN) \
        begin\
          state <= IDLE;\
          AWVALID <= 0;\
          WVALID <= 0;\
          BREADY <= 0;\
          WLAST <= 0;\
          beat_cnt <= 0;\
        end\
      else begin\
        case(state)\
          IDLE: begin\
            //Initiate a burst write\
            AWID <= 4'b0001;\
            AWADDR <= 32'h0000_1000;\
            AWLEN <= 4'd3;\
            AWSIZE <= 3'b010;\
            AWBURST <= 2'b01;\
            AWVALID <= 1'b1;\
            \
            if(AWREADY) begin\
              AWVALID <= 1'b0;\
              state <= DATA_PHASE;\
              WVALID <= 1'b1;\
              beat_cnt <= 0;\
            end\
          end\
          \
          DATA_PHASE: begin\
            if(WVALID && WREADY) begin\
              WID <= AWID;\
              WDATA <= 32'hAAAA_0000 + beat_cnt;\
              WSTRB <= 4'b1111;\
              WLAST <= (beat_cnt == AWLEN);\
              beat_cnt <= beat_cnt + 1;\
              if(WLAST && WREADY)\
                begin\
                  WVALID <= 1'b0;\
                  state <= RESP_PHASE;\
                  BREADY <= 1'b1;\
                end\
            end\
          end\
          \
          RESP_PHASE: begin\
            if(BVALID && BREADY) begin\
              BREADY <= 0;\
              state <= IDLE;\
            end\
          end\
        endcase\
      end\
    end\
endmodule\
\
module axi_write_slave #(\
    parameter ID_WIDTH   = 4,\
    parameter ADDR_WIDTH = 32,\
    parameter DATA_WIDTH = 32\
)(\
    input  wire                     ACLK,\
    input  wire                     ARESETn,\
\
    // Write Address Channel\
    input  wire [ID_WIDTH-1:0]      AWID,\
    input  wire [ADDR_WIDTH-1:0]    AWADDR,\
    input  wire [3:0]               AWLEN,\
    input  wire [2:0]               AWSIZE,\
    input  wire [1:0]               AWBURST,\
    input  wire                     AWVALID,\
    output reg                      AWREADY,\
\
    // Write Data Channel\
    input  wire [ID_WIDTH-1:0]      WID,\
    input  wire [DATA_WIDTH-1:0]    WDATA,\
    input  wire [(DATA_WIDTH/8)-1:0]WSTRB,\
    input  wire                     WLAST,\
    input  wire                     WVALID,\
    output reg                      WREADY,\
\
    // Write Response Channel\
    output reg [ID_WIDTH-1:0]       BID,\
    output reg [1:0]                BRESP,\
    output reg                      BVALID,\
    input  wire                     BREADY\
);\
\
    reg [3:0] beat_cnt;\
    reg [ADDR_WIDTH-1:0] addr_reg;\
\
    always @(posedge ACLK or negedge ARESETn) begin\
        if(!ARESETn) begin\
            AWREADY <= 1'b1;\
            WREADY  <= 1'b0;\
            BVALID  <= 1'b0;\
            beat_cnt <= 0;\
        end else begin\
            if(AWVALID && AWREADY) begin\
                addr_reg <= AWADDR;\
                AWREADY  <= 1'b0;\
                WREADY   <= 1'b1;\
            end\
\
            if(WVALID && WREADY) begin\
                // For simulation, store or display\
                $display("Slave received data: %h at addr %h", WDATA, addr_reg);\
                addr_reg <= addr_reg + (1 << AWSIZE);\
                beat_cnt <= beat_cnt + 1;\
                if(WLAST) begin\
                    WREADY <= 1'b0;\
                    BVALID <= 1'b1;\
                    BID    <= AWID;\
                    BRESP  <= 2'b00; // OKAY\
                end\
            end\
\
            if(BVALID && BREADY) begin\
                BVALID  <= 1'b0;\
                AWREADY <= 1'b1;\
                beat_cnt <= 0;\
            end\
        end\
    end\
endmodule\
\
module axi_write_top #(\
    parameter ID_WIDTH   = 4,\
    parameter ADDR_WIDTH = 32,\
    parameter DATA_WIDTH = 32\
)(\
    input  wire ACLK,\
    input  wire ARESETn\
);\
\
    // Write Address Channel Wires\
    wire [ID_WIDTH-1:0]   awid;\
    wire [ADDR_WIDTH-1:0] awaddr;\
    wire [3:0]            awlen;\
    wire [2:0]            awsize;\
    wire [1:0]            awburst;\
    wire                  awvalid;\
    wire                  awready;\
\
    // Write Data Channel Wires\
\
    wire [ID_WIDTH-1:0]   wid;\
    wire [DATA_WIDTH-1:0] wdata;\
    wire [(DATA_WIDTH/8)-1:0] wstrb;\
    wire                  wlast;\
    wire                  wvalid;\
    wire                  wready;\
\
\
    // Write Response Channel Wires\
    wire [ID_WIDTH-1:0]   bid;\
    wire [1:0]            bresp;\
    wire                  bvalid;\
    wire                  bready;\
\
    // Instantiate AXI Write Master\
\
    axi_write_master #(\
        .ID_WIDTH   (ID_WIDTH),\
        .ADDR_WIDTH (ADDR_WIDTH),\
        .DATA_WIDTH (DATA_WIDTH)\
    ) master_inst (\
        .ACLK     (ACLK),\
        .ARESETn  (ARESETn),\
\
        // Write Address\
        .AWID     (awid),\
        .AWADDR   (awaddr),\
        .AWLEN    (awlen),\
        .AWSIZE   (awsize),\
        .AWBURST  (awburst),\
        .AWVALID  (awvalid),\
        .AWREADY  (awready),\
\
        // Write Data\
        .WID      (wid),\
        .WDATA    (wdata),\
        .WSTRB    (wstrb),\
        .WLAST    (wlast),\
        .WVALID   (wvalid),\
        .WREADY   (wready),\
\
        // Write Response\
        .BID      (bid),\
        .BRESP    (bresp),\
        .BVALID   (bvalid),\
        .BREADY   (bready)\
    );\
\
    // Instantiate AXI Write Slave\
    \
    axi_write_slave #(\
        .ID_WIDTH   (ID_WIDTH),\
        .ADDR_WIDTH (ADDR_WIDTH),\
        .DATA_WIDTH (DATA_WIDTH)\
    ) slave_inst (\
        .ACLK     (ACLK),\
        .ARESETn  (ARESETn),\
\
        // Write Address\
        .AWID     (awid),\
        .AWADDR   (awaddr),\
        .AWLEN    (awlen),\
        .AWSIZE   (awsize),\
        .AWBURST  (awburst),\
        .AWVALID  (awvalid),\
        .AWREADY  (awready),\
\
        // Write Data\
        .WID      (wid),\
        .WDATA    (wdata),\
        .WSTRB    (wstrb),\
        .WLAST    (wlast),\
        .WVALID   (wvalid),\
        .WREADY   (wready),\
\
        // Write Response\
        .BID      (bid),\
        .BRESP    (bresp),\
        .BVALID   (bvalid),\
        .BREADY   (bready)\
    );\
\
endmodule}