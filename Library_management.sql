-- ===================================
-- LIBRARY MANAGEMENT SYSTEM
-- SQL Project Portfolio
-- ===================================

-- 1. DATABASE CREATION
CREATE DATABASE LibraryManagement;
USE LibraryManagement;

-- 2. TABLE CREATION

-- Authors table
CREATE TABLE Authors (
    author_id INT PRIMARY KEY AUTO_INCREMENT,
    author_name VARCHAR(100) NOT NULL,
    country VARCHAR(50),
    birth_year INT
);

-- Books table
CREATE TABLE Books (
    book_id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(200) NOT NULL,
    author_id INT,
    genre VARCHAR(50),
    publication_year INT,
    isbn VARCHAR(20) UNIQUE,
    total_copies INT DEFAULT 1,
    available_copies INT DEFAULT 1,
    FOREIGN KEY (author_id) REFERENCES Authors(author_id)
);

-- Members table
CREATE TABLE Members (
    member_id INT PRIMARY KEY AUTO_INCREMENT,
    member_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(15),
    join_date DATE,
    membership_type VARCHAR(20) DEFAULT 'Regular'
);

-- Borrowing transactions table
CREATE TABLE Borrowings (
    borrowing_id INT PRIMARY KEY AUTO_INCREMENT,
    book_id INT,
    member_id INT,
    borrow_date DATE NOT NULL,
    due_date DATE NOT NULL,
    return_date DATE,
    status VARCHAR(20) DEFAULT 'Borrowed',
    FOREIGN KEY (book_id) REFERENCES Books(book_id),
    FOREIGN KEY (member_id) REFERENCES Members(member_id)
);

-- 3. INSERT SAMPLE DATA

-- Insert Authors
INSERT INTO Authors (author_name, country, birth_year) VALUES
('J.K. Rowling', 'UK', 1965),
('George Orwell', 'UK', 1903),
('Harper Lee', 'USA', 1926),
('F. Scott Fitzgerald', 'USA', 1896),
('Jane Austen', 'UK', 1775),
('Agatha Christie', 'UK', 1890);

-- Insert Books
INSERT INTO Books (title, author_id, genre, publication_year, isbn, total_copies, available_copies) VALUES
('Harry Potter and the Philosopher''s Stone', 1, 'Fantasy', 1997, '978-0439708180', 5, 3),
('1984', 2, 'Dystopian', 1949, '978-0451524935', 4, 4),
('To Kill a Mockingbird', 3, 'Fiction', 1960, '978-0061120084', 3, 2),
('The Great Gatsby', 4, 'Classic', 1925, '978-0743273565', 4, 3),
('Pride and Prejudice', 5, 'Romance', 1813, '978-0141439518', 5, 5),
('Murder on the Orient Express', 6, 'Mystery', 1934, '978-0062693662', 3, 1);

-- Insert Members
INSERT INTO Members (member_name, email, phone, join_date, membership_type) VALUES
('Alice Johnson', 'alice.j@email.com', '555-0101', '2024-01-15', 'Premium'),
('Bob Smith', 'bob.smith@email.com', '555-0102', '2024-03-20', 'Regular'),
('Carol White', 'carol.w@email.com', '555-0103', '2024-02-10', 'Premium'),
('David Brown', 'david.b@email.com', '555-0104', '2024-04-05', 'Regular'),
('Emma Davis', 'emma.d@email.com', '555-0105', '2024-01-28', 'Regular');

-- Insert Borrowings
INSERT INTO Borrowings (book_id, member_id, borrow_date, due_date, return_date, status) VALUES
(1, 1, '2024-10-01', '2024-10-15', '2024-10-14', 'Returned'),
(2, 2, '2024-10-05', '2024-10-19', NULL, 'Borrowed'),
(3, 3, '2024-10-08', '2024-10-22', NULL, 'Borrowed'),
(4, 1, '2024-10-10', '2024-10-24', NULL, 'Borrowed'),
(1, 4, '2024-10-15', '2024-10-29', NULL, 'Borrowed'),
(6, 5, '2024-09-20', '2024-10-04', NULL, 'Overdue');

-- 4. USEFUL QUERIES

-- Query 1: Find all available books
SELECT b.title, a.author_name, b.genre, b.available_copies
FROM Books b
JOIN Authors a ON b.author_id = a.author_id
WHERE b.available_copies > 0
ORDER BY b.title;

-- Query 2: List all currently borrowed books with member details
SELECT 
    m.member_name,
    m.email,
    b.title,
    a.author_name,
    br.borrow_date,
    br.due_date,
    DATEDIFF(CURRENT_DATE, br.due_date) AS days_overdue
FROM Borrowings br
JOIN Members m ON br.member_id = m.member_id
JOIN Books b ON br.book_id = b.book_id
JOIN Authors a ON b.author_id = a.author_id
WHERE br.status IN ('Borrowed', 'Overdue')
ORDER BY br.due_date;

-- Query 3: Find overdue books
SELECT 
    m.member_name,
    m.phone,
    b.title,
    br.due_date,
    DATEDIFF(CURRENT_DATE, br.due_date) AS days_overdue
FROM Borrowings br
JOIN Members m ON br.member_id = m.member_id
JOIN Books b ON br.book_id = b.book_id
WHERE br.return_date IS NULL AND br.due_date < CURRENT_DATE
ORDER BY days_overdue DESC;

-- Query 4: Most popular books (most borrowed)
SELECT 
    b.title,
    a.author_name,
    COUNT(br.borrowing_id) AS times_borrowed
FROM Books b
JOIN Authors a ON b.author_id = a.author_id
LEFT JOIN Borrowings br ON b.book_id = br.book_id
GROUP BY b.book_id, b.title, a.author_name
ORDER BY times_borrowed DESC
LIMIT 5;

-- Query 5: Member borrowing history
SELECT 
    m.member_name,
    b.title,
    br.borrow_date,
    br.return_date,
    br.status
FROM Members m
JOIN Borrowings br ON m.member_id = br.member_id
JOIN Books b ON br.book_id = b.book_id
WHERE m.member_id = 1
ORDER BY br.borrow_date DESC;

-- Query 6: Books by genre with availability
SELECT 
    genre,
    COUNT(*) AS total_books,
    SUM(total_copies) AS total_copies,
    SUM(available_copies) AS available_copies
FROM Books
GROUP BY genre
ORDER BY total_books DESC;

-- 5. STORED PROCEDURES

-- Procedure to borrow a book
DELIMITER //
CREATE PROCEDURE BorrowBook(
    IN p_book_id INT,
    IN p_member_id INT
)
BEGIN
    DECLARE v_available INT;
    
    -- Check if book is available
    SELECT available_copies INTO v_available
    FROM Books
    WHERE book_id = p_book_id;
    
    IF v_available > 0 THEN
        -- Insert borrowing record
        INSERT INTO Borrowings (book_id, member_id, borrow_date, due_date, status)
        VALUES (p_book_id, p_member_id, CURRENT_DATE, DATE_ADD(CURRENT_DATE, INTERVAL 14 DAY), 'Borrowed');
        
        -- Update available copies
        UPDATE Books
        SET available_copies = available_copies - 1
        WHERE book_id = p_book_id;
        
        SELECT 'Book borrowed successfully!' AS message;
    ELSE
        SELECT 'Book not available!' AS message;
    END IF;
END //
DELIMITER ;

-- Procedure to return a book
DELIMITER //
CREATE PROCEDURE ReturnBook(
    IN p_borrowing_id INT
)
BEGIN
    DECLARE v_book_id INT;
    
    -- Get book_id from borrowing record
    SELECT book_id INTO v_book_id
    FROM Borrowings
    WHERE borrowing_id = p_borrowing_id;
    
    -- Update borrowing record
    UPDATE Borrowings
    SET return_date = CURRENT_DATE, status = 'Returned'
    WHERE borrowing_id = p_borrowing_id;
    
    -- Update available copies
    UPDATE Books
    SET available_copies = available_copies + 1
    WHERE book_id = v_book_id;
    
    SELECT 'Book returned successfully!' AS message;
END //
DELIMITER ;

-- 6. VIEWS

-- View for current library inventory
CREATE VIEW CurrentInventory AS
SELECT 
    b.book_id,
    b.title,
    a.author_name,
    b.genre,
    b.total_copies,
    b.available_copies,
    (b.total_copies - b.available_copies) AS borrowed_copies
FROM Books b
JOIN Authors a ON b.author_id = a.author_id;

-- View for overdue books
CREATE VIEW OverdueBooks AS
SELECT 
    br.borrowing_id,
    m.member_name,
    m.email,
    m.phone,
    b.title,
    br.due_date,
    DATEDIFF(CURRENT_DATE, br.due_date) AS days_overdue
FROM Borrowings br
JOIN Members m ON br.member_id = m.member_id
JOIN Books b ON br.book_id = b.book_id
WHERE br.return_date IS NULL AND br.due_date < CURRENT_DATE;

